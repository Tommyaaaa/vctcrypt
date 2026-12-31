import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import 'vfs_limits.dart';

/// Browser stand-in for the file system: produced files live here until
/// the user downloads them.
///
/// v3.0.1 (W-10): key files are session-only by default. Persisting them to
/// localStorage is now an explicit opt-in (and can be cleared from the Keys
/// screen); previously every key was written to localStorage as soon as it
/// was created or imported.
const String _keysDir = 'VCTCrypt-Keys';
const String _lsPrefix = 'vctcrypt.key.';
const String _lsPersistFlag = 'vctcrypt.keysPersist';

/// v2.7.10 (audit AD-04): bound the in-memory store. v2.8.0 (AE-02/AE-03):
/// the cap follows the engine's own limits instead of a single 64 MB value -
/// plaintext inputs use `_maxFileBytes` (64 MB) while `.VCT` containers use
/// `_maxVctBytes` (160 MB), so a valid 100 MB container is no longer
/// rejected before the decryptor sees it. We also no longer evict entries:
/// dropping a file another screen still references made downloads fail
/// silently, so an over-budget pick is now refused with a visible message.
const int _maxPickedBytes = 64 * 1024 * 1024;
const int _maxPickedVctBytes = 160 * 1024 * 1024;
// v3.0.3 (AI-02): a maximum-size VCT container (160 MiB) plus its decrypted
// plaintext (up to 160 MiB) must both fit while decrypting, so the previous
// 256 MiB total cap made real 160 MiB containers impossible to open. 384 MiB
// leaves headroom for keys and the writer copy while still bounding the store.
const int _maxStoreBytes = 384 * 1024 * 1024;

final Map<String, Uint8List> _store = _hydrateKeys();
final Random _rng = Random.secure();

/// v2.7.6 (audit Y-06): web paths are simple names inside the in-memory
/// store, but normalise anyway so "./foo" and "foo" cannot both exist.
/// v2.7.7 (Z-12): strip trailing dots/spaces before comparing, matching the
/// native side, so "note.txt" and "note.txt. " can't bypass the guard.
///
/// v2.7.8 (audit Z-12 follow-up): the store is a case-SENSITIVE
/// `Map<String, Uint8List>`, so the comparison must be case-sensitive too.
/// Lower-casing here (as v2.7.7 still did, despite the release notes claiming
/// otherwise) made "Foo" and "foo" collide and falsely reject a legitimate
/// second file. Keep the trailing dot/space strip, drop the toLowerCase.
bool samePath(String a, String b) {
  String norm(String s) => p.normalize(s).replaceAll(RegExp(r'[. ]+$'), '');
  return norm(a) == norm(b);
}

/// v2.7.2 (audit A-S-12): a failed localStorage write is no longer
/// swallowed. The UI checks this after generating a key so it can offer a
/// backup download instead of silently losing the key on reload.
String? _lastKeyPersistError;

String? takeKeyPersistError() {
  final e = _lastKeyPersistError;
  _lastKeyPersistError = null;
  return e;
}

Map<String, Uint8List> _hydrateKeys() {
  final out = <String, Uint8List>{};
  try {
    final ls = html.window.localStorage;
    for (final key in ls.keys) {
      if (!key.startsWith(_lsPrefix)) continue;
      // A single corrupt entry must not drop the remaining keys.
      try {
        final b64 = ls[key];
        if (b64 == null) continue;
        out['$_keysDir/${key.substring(_lsPrefix.length)}'] = base64Decode(b64);
      } catch (_) {
        continue;
      }
    }
  } catch (_) {}
  return out;
}

bool get isWebPlatform => true;

// v3.0.0: the browser has no filesystem directories; these no-ops keep the
// shared main.dart compile-time identical on web and native.
void setDocumentsDirectoryProvider(Future<String> Function()? provider) {}
void setExternalStorageDirectoryProvider(Future<String> Function()? provider) {}
bool get isMobileApp => false;

Uint8List readBytes(String path) {
  final b = _store[path];
  if (b == null) throw StateError('Missing web file: $path');
  return b;
}

/// Browser stand-in for streamed reads: the bytes are already in memory,
/// so hand them out in slices to keep the hashing loop identical.
Stream<List<int>> readChunks(String path) async* {
  final b = readBytes(path);
  const chunkSize = 1 << 20;
  for (var i = 0; i < b.length; i += chunkSize) {
    final end = i + chunkSize < b.length ? i + chunkSize : b.length;
    yield b.sublist(i, end);
  }
}

Uint8List readPrefix(String path, int maxBytes) {
  final b = readBytes(path);
  return b.length <= maxBytes ? b : b.sublist(0, maxBytes);
}

int lengthOf(String path) {
  final b = _store[path];
  if (b == null) throw StateError('Missing web file: $path');
  return b.length;
}

DateTime modifiedOf(String path) => DateTime.now();

bool existsAt(String path) => _store.containsKey(path);

void writeBytes(String path, List<int> data) {
  final bytes = Uint8List.fromList(data);
  // v3.0.2 (AF-02): the in-memory store is shared by every input, output
  // and key copy, so enforce the same 256 MB ceiling the picker uses here
  // too - not only inside the streaming ByteWriter (192 MiB).
  var total = bytes.length;
  _store.forEach((k, v) {
    if (k != path) total += v.length;
  });
  if (total > _maxStoreBytes) {
    throw const VfsLimitException('MEMORY_FULL');
  }
  _store[path] = bytes;
  if (path.startsWith('$_keysDir/') && keyPersistenceEnabled) {
    try {
      html.window.localStorage['$_lsPrefix${p.basename(path)}'] =
          base64Encode(bytes);
    } catch (e) {
      // Quota exceeded / storage disabled (private mode, site data
      // blocked). Remember it so the Keys screen can warn and offer a
      // download before the tab is closed (audit A-S-12).
      _lastKeyPersistError = e.toString();
    }
  }
}

// ---- Key persistence opt-in (v3.0.1, W-10) ----

/// True only when the user explicitly opted in to remembering key files in
/// this browser. Defaults to false (session-only).
bool get keyPersistenceEnabled {
  try {
    return html.window.localStorage[_lsPersistFlag] == '1';
  } catch (_) {
    return false;
  }
}

/// Number of key files currently stored in localStorage (including keys
/// left behind by older versions).
int get persistedKeyCount {
  try {
    final ls = html.window.localStorage;
    var n = 0;
    for (final k in ls.keys) {
      if (k.startsWith(_lsPrefix)) n++;
    }
    return n;
  } catch (_) {
    return 0;
  }
}

void setKeyPersistenceEnabled(bool on) {
  try {
    final ls = html.window.localStorage;
    if (on) {
      ls[_lsPersistFlag] = '1';
      for (final e in _store.entries) {
        if (!e.key.startsWith('$_keysDir/')) continue;
        try {
          ls['$_lsPrefix${p.basename(e.key)}'] = base64Encode(e.value);
        } catch (err) {
          _lastKeyPersistError = err.toString();
        }
      }
    } else {
      ls.remove(_lsPersistFlag);
      _removePersistedEntries();
    }
  } catch (err) {
    _lastKeyPersistError = err.toString();
  }
}

void _removePersistedEntries() {
  try {
    final ls = html.window.localStorage;
    final del = <String>[];
    for (final k in ls.keys) {
      if (k.startsWith(_lsPrefix)) del.add(k);
    }
    for (final k in del) {
      ls.remove(k);
    }
  } catch (_) {}
}

/// Forgets every key file stored in this browser (both the localStorage
/// copy and the in-session copy), zeroising the memory first.
void clearPersistedKeys() {
  try {
    final ls = html.window.localStorage;
    final del = <String>[];
    for (final k in ls.keys) {
      if (k.startsWith(_lsPrefix)) del.add(k);
    }
    for (final k in del) {
      final path = '$_keysDir/${k.substring(_lsPrefix.length)}';
      final b = _store[path];
      if (b != null) {
        try {
          b.fillRange(0, b.length, 0);
        } catch (_) {}
        _store.remove(path);
      }
      ls.remove(k);
    }
    // v3.0.2 (AH-01): the opt-in flag has a different prefix, so the old
    // clear loop left it behind and the switch stayed "on" - newly created
    // or imported keys then silently landed in localStorage again.
    ls.remove(_lsPersistFlag);
  } catch (_) {}
}

/// v3.0.1 (AF-05d): cap on the bytes a single writer may accumulate in the
/// browser heap (input files are capped at 64/160 MB by the picker; a V5
/// container is at most ~2x its input, so 192 MiB is never legitimate).
const int _maxWriterBytes = 192 * 1024 * 1024;

/// v3.0.0: browser-side streaming writer. The bytes still live in memory
/// (that is all a page has), but the chunked V5 engine no longer makes
/// full-size intermediate copies while producing them.
class ByteWriter {
  final String path;
  final BytesBuilder _buf = BytesBuilder(copy: true);
  int written = 0;
  bool _closed = false;

  ByteWriter._(this.path);

  void add(List<int> data) {
    if (_closed) throw StateError('writer closed');
    if (data.isEmpty) return;
    if (written + data.length > _maxWriterBytes) {
      _buf.clear();
      written = 0;
      _closed = true;
      throw const VfsLimitException('FILE_TOO_LARGE');
    }
    _buf.add(data);
    written += data.length;
  }

  Future<void> flush() async {}

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    writeBytes(path, _buf.takeBytes());
  }

  Future<void> abort() async {
    _closed = true;
    _buf.clear();
  }
}

ByteWriter openByteWriter(String path) => ByteWriter._(path);

Future<void> shredAt(String path, {bool quick = false}) async {
  deleteAt(path);
}

void deleteAt(String path) {
  // Best-effort zeroisation: overwrite the bytes before dropping the
  // reference so decrypted plaintext does not linger in the JS heap until
  // the next GC (NEW-04). This cannot force collection, but it narrows the
  // window and mirrors the native side's intent.
  final b = _store[path];
  if (b != null) {
    try {
      b.fillRange(0, b.length, 0);
    } catch (_) {}
  }
  _store.remove(path);
  if (path.startsWith('$_keysDir/')) {
    try {
      html.window.localStorage.remove('$_lsPrefix${p.basename(path)}');
    } catch (_) {}
  }
}

// ---- Recipient key files (.vctpub / .vctkey) ----

Future<String> keysDirectory() async => _keysDir;

List<String> listKeyFiles(String dir) {
  final prefix = '$dir/';
  final out = <String>[
    for (final path in _store.keys)
      if (path.startsWith(prefix) &&
          (path.endsWith('.vctpub') || path.endsWith('.vctkey')))
        path,
  ];
  out.sort();
  return out;
}

/// Keep a picked `File` in memory and return the virtual path the engine
/// understands. Without this the engine has nothing to read: browsers
/// expose bytes, never a durable path.
///
/// Returns null when the file exceeds its per-file ceiling or would push the
/// store past `_maxStoreBytes` (v2.7.10 / AD-04, refined in v2.8.0 for
/// AE-02/AE-03). Callers skip that entry and tell the user.
String? storePickedFileBytes(String name, Uint8List bytes) {
  final isContainer = name.toLowerCase().endsWith('.vct');
  final perFile = isContainer ? _maxPickedVctBytes : _maxPickedBytes;
  if (bytes.length > perFile) {
    // v3.0.2 (AF-04): distinguish a single too-large file from a full
    // in-memory store so a 1 KB rejection is not mislabelled.
    _lastStoreRejectCode = 'FILE_TOO_LARGE';
    return null;
  }
  var total = bytes.length;
  for (final b in _store.values) {
    total += b.length;
  }
  // Never evict: a path may still be referenced by a screen (input or a
  // decrypted output), and silently dropping it breaks download/share.
  if (total > _maxStoreBytes) {
    _lastStoreRejectCode = 'MEMORY_FULL';
    return null;
  }
  _lastStoreRejectCode = null;
  final path = _uniquePath(_safeName(name));
  _store[path] = bytes;
  return path;
}

String? _lastStoreRejectCode;

/// Why the last `storePickedFileBytes` / `importDroppedFile` call refused a
/// file (`FILE_TOO_LARGE`, `MEMORY_FULL` or `DROP_READ_ERROR`), or null on
/// success.
String? takeStoreRejectCode() {
  final c = _lastStoreRejectCode;
  _lastStoreRejectCode = null;
  return c;
}

/// Turn a dropped blob URL into a stored virtual file. desktop_drop gives
/// browser drops only a blob: URL plus the original name.
Future<String?> importDroppedFile(String path, String name) async {
  _lastStoreRejectCode = null;
  if (_store.containsKey(path)) return path;
  try {
    final req = html.HttpRequest();
    req.open('GET', path);
    req.responseType = 'arraybuffer';
    final done = Completer<html.HttpRequest>();
    req.onLoad.listen((_) => done.complete(req));
    req.onError.listen((_) => done.completeError(StateError('drop failed')));
    req.send();
    final loaded = await done.future;
    final buffer = loaded.response as ByteBuffer;
    return storePickedFileBytes(name, Uint8List.view(buffer));
  } catch (_) {
    // v3.0.3 (AI-04): tell the user a dropped file could not be read instead
    // of mislabelling every import failure as FILE_TOO_LARGE.
    _lastStoreRejectCode = 'DROP_READ_ERROR';
    return null;
  }
}

String _safeName(String raw) {
  // v2.7.7 (NEW-03): strip bidi overrides, zero-width and control bytes
  // before the name reaches the UI or the <a download> attribute, so a file
  // like "photo\u202Egpj.exe" cannot spoof its displayed extension — the
  // same class X-02 fixed for decrypted output names and Z-04 for release
  // notes.
  var name = raw
      .replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '')
      .replaceAll(
          RegExp(r'[\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]'), '')
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
      .trim();
  name = name.replaceAll(RegExp(r'[. ]+$'), '');
  if (name.isEmpty) name = 'file';
  return name;
}

String _uniquePath(String name) {
  if (!_store.containsKey(name)) return name;
  final dot = name.lastIndexOf('.');
  final stem = dot > 0 ? name.substring(0, dot) : name;
  final ext = dot > 0 ? name.substring(dot) : '';
  var i = 1;
  var candidate = '$stem ($i)$ext';
  while (_store.containsKey(candidate)) {
    i++;
    candidate = '$stem ($i)$ext';
  }
  return candidate;
}

Future<String> outputPathFor(String safeName, String? inputPath) async {
  return _uniquePath(_safeName(safeName));
}

Future<String> createTempText(String text) async {
  final id = List.generate(
    16,
    (_) => _rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final path = 'note-$id.txt';
  _store[path] = Uint8List.fromList(utf8.encode(text));
  return path;
}

/// v2.7.5 (audit X-12): the native side uses a private 0700 directory and
/// a 128-bit random name; the web side used to return [prefix] verbatim
/// (the caller passed a timestamp, so two decrypts in the same microsecond
/// overwrote each other). Add the same random suffix here.
String tempPath(String prefix) {
  final id = List.generate(
    16,
    (_) => _rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return '${prefix}_$id.tmp';
}

/// Trigger a normal browser download for one stored file.
Future<bool> downloadFile(String path, {String? name}) async {
  final bytes = _store[path];
  if (bytes == null) return false;
  // downloadBytes copies the bytes into a Blob, so it is safe to drop the
  // store reference afterwards.
  downloadBytes(name ?? p.basename(path), bytes);
  // Best-effort: once the user has downloaded a decrypted output, clear it
  // from memory. Persisted key files (.vctpub/.vctkey) are kept — they are
  // the user's key store (NEW-04).
  if (!path.startsWith('$_keysDir/')) {
    try {
      bytes.fillRange(0, bytes.length, 0);
    } catch (_) {}
    _store.remove(path);
  }
  return true;
}

Future<void> saveBytes(String name, List<int> bytes) async {
  downloadBytes(name, bytes);
}

void downloadBytes(String name, List<int> bytes) {
  final blob = html.Blob([Uint8List.fromList(bytes)]);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', name)
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
}
