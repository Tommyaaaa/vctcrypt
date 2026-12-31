import 'dart:io';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// v3.0.0: this file is pure Dart (no Flutter/path_provider import) so the
/// crypto core can be compiled into the CLI. The Flutter app registers the
/// platform directories once in main(); CLI / tests fall back to the
/// standard home/Documents location.
Future<String> Function()? _documentsDirProvider;
Future<String> Function()? _externalDirProvider;

void setDocumentsDirectoryProvider(Future<String> Function()? provider) {
  _documentsDirProvider = provider;
}

void setExternalStorageDirectoryProvider(Future<String> Function()? provider) {
  _externalDirProvider = provider;
}

String _homeDir() {
  final env = Platform.environment;
  if (Platform.isWindows) {
    return env['USERPROFILE'] ?? env['HOMEDRIVE'] ?? Directory.current.path;
  }
  return env['HOME'] ?? Directory.current.path;
}

Future<String> _defaultDocumentsDir() async {
  final home = _homeDir();
  final docs = p.join(home, 'Documents');
  return Directory(docs).existsSync() ? docs : home;
}

bool get isWebPlatform => false;
bool get isMobileApp => Platform.isIOS || Platform.isAndroid;

// v3.0.1 (W-10): key persistence is a browser-only concept; native builds
// always write real files under the Documents folder.
bool get keyPersistenceEnabled => false;
int get persistedKeyCount => 0;
void setKeyPersistenceEnabled(bool on) {}
void clearPersistedKeys() {}
String? takeStoreRejectCode() => null;

/// Files dropped on the window come with real paths on native builds.
Future<String?> importDroppedFile(String path, String name) async =>
    File(path).existsSync() ? path : null;

Uint8List readBytes(String path) => File(path).readAsBytesSync();

/// v2.7.6 (audit Y-06): true when [a] and [b] refer to the same file.
/// `p.equals` only normalises separators, so "/tmp/foo" vs "./foo",
/// Windows case folding, trailing dots/spaces and symlinks all slipped
/// past the X-20 guard and could overwrite the plaintext before shredding
/// the ciphertext.
bool samePath(String a, String b) {
  String norm(String s) {
    var v = p.absolute(s);
    if (Platform.isWindows) {
      v = v.replaceAll(RegExp(r'[. ]+$'), '').toLowerCase();
    }
    return p.normalize(v);
  }

  try {
    final fa = File(a);
    final fb = File(b);
    if (fa.existsSync() && fb.existsSync()) {
      final ra = fa.resolveSymbolicLinksSync();
      final rb = fb.resolveSymbolicLinksSync();
      if (Platform.isWindows) {
        return ra.toLowerCase() == rb.toLowerCase();
      }
      return ra == rb;
    }
  } catch (_) {/* fall through to lexical comparison */}
  return norm(a) == norm(b);
}

/// Chunked read used by the checksum screen so large files are never
/// loaded into memory on native builds.
Stream<List<int>> readChunks(String path) => File(path).openRead();

Uint8List readPrefix(String path, int maxBytes) {
  final f = File(path);
  final size = f.lengthSync();
  final raf = f.openSync(mode: FileMode.read);
  try {
    return raf.readSync(size < maxBytes ? size : maxBytes);
  } finally {
    raf.closeSync();
  }
}

int lengthOf(String path) => File(path).lengthSync();

DateTime modifiedOf(String path) => File(path).lastModifiedSync();

bool existsAt(String path) => File(path).existsSync();

void writeBytes(String path, List<int> data) {
  final f = File(path);
  // v2.7.5 (audit X-14): a fixed "$path.vctpart" let two concurrent writes
  // share one temporary file. Use a random suffix per call.
  final rng = Random.secure();
  final suffix = List.generate(
    8,
    (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final tmp = File('$path.$suffix.vctpart');
  try {
    tmp.writeAsBytesSync(data, flush: true);
    tmp.renameSync(path);
  } on FileSystemException {
    // v2.7.6 (audit Y-10): never delete the target before the rename has
    // succeeded, and never delete the only complete copy (tmp) until the
    // direct write below has succeeded. The old order could leave neither
    // the target nor the temp file on disk if both steps failed.
    try {
      final raf = f.openSync(mode: FileMode.write);
      try {
        raf.writeFromSync(data);
        raf.flushSync();
      } finally {
        raf.closeSync();
      }
      try {
        tmp.deleteSync();
      } catch (_) {}
    } catch (e) {
      // Direct write failed too: leave tmp in place so the data is not lost.
      rethrow;
    }
  }
}

/// v3.0.0: streaming writer used by the V5 chunked engine. Bytes go to a
/// random temporary file next to [path]; [close] atomically renames it into
/// place, so a crash mid-encryption never leaves a half-written container
/// under the final name. [abort] removes the temporary file.
class ByteWriter {
  final String path;
  final File _tmp;
  final IOSink _sink;
  int written = 0;
  bool _closed = false;

  ByteWriter._(this.path, this._tmp, this._sink);

  void add(List<int> data) {
    if (_closed) throw StateError('writer closed');
    if (data.isEmpty) return;
    _sink.add(data);
    written += data.length;
  }

  /// Wait until the OS sink has drained everything added so far. Keeps the
  /// in-flight queue bounded when a producer adds many chunks without other
  /// awaits (e.g. the random-filler writer).
  Future<void> flush() async {
    if (_closed) return;
    await _sink.flush();
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _sink.flush();
    await _sink.close();
    try {
      _tmp.renameSync(path);
    } on FileSystemException {
      // Windows / cross-device fallback: stream-copy into the target without
      // loading the whole file, then drop the temp copy.
      final raf = File(path).openSync(mode: FileMode.write);
      try {
        final src = _tmp.openSync(mode: FileMode.read);
        try {
          while (true) {
            final b = src.readSync(1 << 20);
            if (b.isEmpty) break;
            raf.writeFromSync(b);
          }
          raf.flushSync();
        } finally {
          src.closeSync();
        }
      } finally {
        raf.closeSync();
      }
      try {
        _tmp.deleteSync();
      } catch (_) {}
    }
  }

  Future<void> abort() async {
    if (_closed) return;
    _closed = true;
    try {
      await _sink.close();
    } catch (_) {}
    try {
      if (_tmp.existsSync()) _tmp.deleteSync();
    } catch (_) {}
  }
}

ByteWriter openByteWriter(String path) {
  final rng = Random.secure();
  final suffix = List.generate(
    8,
    (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final tmp = File('$path.$suffix.vctpart');
  final sink = tmp.openWrite();
  return ByteWriter._(path, tmp, sink);
}

Future<void> shredAt(String path, {bool quick = false}) async {
  final f = File(path);
  if (!f.existsSync()) return;
  final size = f.lengthSync();
  final rng = Random.secure();
  final raf = f.openSync(mode: FileMode.write);
  try {
    // v2.7.5 (audit X-08): `quick` only overwrites the first 4 KB and then
    // unlinks - on a 64 MB container that is 0.01% coverage, so most
    // ciphertext survives in free space. This is a deliberate trade for
    // speed; it is not a physical-media guarantee. Use the full path when
    // the adversary may image the disk.
    final cap = quick ? 4 * 1024 : size;
    const chunkSize = 64 * 1024;
    var remaining = cap;
    while (remaining > 0) {
      final n = remaining > chunkSize ? chunkSize : remaining;
      final buf = Uint8List(n);
      for (int i = 0; i < n; i++) {
        buf[i] = rng.nextInt(256);
      }
      raf.writeFromSync(buf);
      remaining -= n;
    }
    raf.flushSync();
  } finally {
    raf.closeSync();
  }
  try {
    f.deleteSync();
  } catch (_) {}
}

/// Resolve where a produced file should be written.
/// Desktop: next to the input. Mobile app: Documents / external files
/// (the pickers hand us sandbox copies, so "next to the input" would be
/// invisible to file managers).
Future<String> outputPathFor(String safeName, String? inputPath) async {
  // v3.0.1: decide by "is this the Flutter mobile app" (providers registered
  // in main.dart), not by platform string. A CLI binary compiled for Android
  // and run under Termux reports Platform.isAndroid but has no picker
  // sandbox, so it must write next to the input like the desktop CLI.
  final mobileApp = (Platform.isIOS || Platform.isAndroid) &&
      (_documentsDirProvider != null || _externalDirProvider != null);
  if (!mobileApp) {
    final baseDir = p.dirname(inputPath ?? '.');
    var out = p.join(baseDir, safeName);
    if (inputPath != null && p.equals(out, inputPath)) {
      final dot = safeName.lastIndexOf('.');
      final stem = dot > 0 ? safeName.substring(0, dot) : safeName;
      final ext = dot > 0 ? safeName.substring(dot) : '';
      out = p.join(baseDir, '${stem}_enc$ext');
    }
    out = _uniquePath(out);
    if (!p.isWithin(baseDir, out)) {
      out = p.join(baseDir, 'decrypted_file');
    }
    return out;
  }

  String baseDir;
  try {
    if (Platform.isIOS) {
      baseDir = await (_documentsDirProvider?.call() ?? _defaultDocumentsDir());
    } else {
      final ext = await _externalDirProvider?.call();
      baseDir = ext ??
          await (_documentsDirProvider?.call() ?? _defaultDocumentsDir());
    }
  } catch (_) {
    final dir = p.dirname(inputPath ?? '.');
    final out = p.join(dir, safeName);
    return p.isWithin(dir, out) ? out : p.join(dir, 'decrypted_file');
  }

  var out = p.join(baseDir, safeName);
  if (inputPath != null && p.equals(out, inputPath)) {
    final dot = safeName.lastIndexOf('.');
    final stem = dot > 0 ? safeName.substring(0, dot) : safeName;
    final ext = dot > 0 ? safeName.substring(dot) : '';
    out = p.join(baseDir, '${stem}_enc$ext');
  }
  out = _uniquePath(out);
  if (!p.isWithin(baseDir, out)) {
    out = p.join(baseDir, 'decrypted_file');
  }
  return out;
}

String _uniquePath(String path) {
  if (!File(path).existsSync()) return path;
  final dir = p.dirname(path);
  final base = p.basename(path);
  final dot = base.lastIndexOf('.');
  final stem = dot > 0 ? base.substring(0, dot) : base;
  final ext = dot > 0 ? base.substring(dot) : '';
  var i = 1;
  var candidate = path;
  while (File(candidate).existsSync()) {
    candidate = p.join(dir, '$stem ($i)$ext');
    i++;
  }
  return candidate;
}

/// Plaintext hand-off file for Secure Notes - private temp directory,
/// random name, 0700/0600 permissions where the OS supports it.
Future<String> createTempText(String text) async {
  final dir = Directory(p.join(Directory.systemTemp.path, 'vctcrypt_notes'));
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }
  if (!Platform.isWindows) {
    try {
      Process.runSync('chmod', ['700', dir.path]);
    } catch (_) {}
  }
  final id = List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final tmp = File(p.join(dir.path, 'note-$id.txt'));
  tmp.createSync(exclusive: true);
  if (!Platform.isWindows) {
    try {
      Process.runSync('chmod', ['600', tmp.path]);
    } catch (_) {}
  }
  tmp.writeAsStringSync(text, flush: true);
  return tmp.path;
}

/// Transient path used by the note reader (shredded immediately).
///
/// v2.6.1 (N-02): this used to hand out a predictable name directly in
/// the shared temp directory, while carrying DECRYPTED note text. It now
/// lives in the same private 0700 directory the note writer uses, under
/// a random 128-bit name.
String tempPath(String prefix) {
  final dir = Directory(p.join(Directory.systemTemp.path, 'vctcrypt_notes'));
  if (!dir.existsSync()) dir.createSync(recursive: true);
  if (!Platform.isWindows) {
    try {
      Process.runSync('chmod', ['700', dir.path]);
    } catch (_) {}
  }
  final id = List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return p.join(dir.path, '${prefix}_$id.tmp');
}

// ---- Recipient key files (.vctpub / .vctkey) ----

/// Key files live in the user's Documents folder on native builds.
Future<String> keysDirectory() async {
  return _documentsDirProvider?.call() ?? _defaultDocumentsDir();
}

/// Existing .vctpub / .vctkey files in [dir], sorted for stable display.
List<String> listKeyFiles(String dir) {
  try {
    return [
      for (final f in Directory(dir).listSync(followLinks: false))
        if (f is File) f.path,
    ]..sort();
  } catch (_) {
    return <String>[];
  }
}

/// Native builds always have a real file system, so a key write cannot
/// silently fail the way browser localStorage can (audit A-S-12).
String? takeKeyPersistError() => null;

void deleteAt(String path) {
  try {
    File(path).deleteSync();
  } catch (_) {}
}

String? storePickedFileBytes(String name, Uint8List bytes) {
  final dir = Directory(p.join(Directory.systemTemp.path, 'vctcrypt_picked'));
  if (!dir.existsSync()) dir.createSync(recursive: true);
  final id = List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final path = p.join(dir.path, '${id}_${p.basename(name)}');
  File(path).writeAsBytesSync(bytes, flush: true);
  return path;
}

/// Native builds use the share sheet instead of a browser download.
Future<bool> downloadFile(String path, {String? name}) async => false;

/// Native builds already wrote the file to disk.
Future<void> saveBytes(String name, List<int> bytes) async {}
