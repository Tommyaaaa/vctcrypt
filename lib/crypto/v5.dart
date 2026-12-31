/// VCTCrypt - V5 format engine (v3.0.0)
///
/// Streaming, chunked AES-256-GCM container with:
///   - Argon2id password wraps (real + decoy) and an Argon2id duress tag
///   - a list of ML-KEM-768 recipient wrap slots (multi-recipient)
///   - equal-length real/decoy bodies (random filler when no decoy is set)
///   - a header MAC under the content key, bound into every chunk's AAD
///
/// Byte-level layout is specified in docs/V5_SPEC.md. Everything in this
/// file is pure Dart (no Flutter imports) so the CLI and GUI share it.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:hashlib/hashlib.dart' as hashlib;
import 'package:path/path.dart' as p;

import '../platform/vfs.dart' as vfs;
import '../platform/vfs_limits.dart';
import 'fast_gcm.dart';
import 'vct_keys.dart';
import 'vct_names.dart';
import 'vendor/mlkem/mlkem.dart';

// ---- Constants (see docs/V5_SPEC.md) ----

/// 12-byte file magic.
const magicV5 = 'VCTCRYPT5\x00\x00\x00';

const v5Version = 0x01;
const _prefixLen = 52;
const _coreFixedLen = 276; // prefix + 224 bytes of wrap/duress/nonce fields
const _saltLen = 16;
const _nonceLen = 12;
const _cekLen = 32;
const _tagLen = 16;
const _macLen = 32;
const _wrapLen = 48; // 32-byte wrapped CEK + 16-byte GCM tag
const _kemCtLen = 1088;
const _slotLen = _kemCtLen + _nonceLen + _cekLen + _tagLen; // 1148
const _headerMacLen = 64; // real 32 + decoy 32
const _maxRecipients = 32;

const _minChunkSize = 4096;
const _maxChunkSize = 16 * 1024 * 1024;
const _minArgonMem = 8192; // KiB
// v3.0.1 (AF-16): the decrypt-side ceiling was 256 MiB / 10 iterations, which
// let a ~340-byte file force ~7 s and ~270 MiB of Argon2id work. The default
// profile (19 MiB / t=2) is far below this practical cap.
const _maxArgonMem = 65536; // KiB
const _minArgonIters = 1;
const _maxArgonIters = 3;
const _minArgonPar = 1;
const _maxArgonPar = 4;

/// Largest length field we will accept. Keeps every value exactly
/// representable on the web (IEEE-754 safe integer range) and rejects
/// crafted 0xFFFF... headers.
/// 2^50 written as a literal: `1 << 50` truncates to 32 bits on the web
/// (dart2js shift semantics) and would reject every file there.
const _maxLen = 1125899906842624;

const _minPasswordChars = 8;

const _pwLabel = 'VCT5::PW';
const _kwLabel = 'VCT5::KW';
const _kemLabel = 'VCT5::KEM';
const _hdrLabel = 'VCT5::HDR';
const _ckLabel = 'VCT5::CK';
const _cnLabel = 'VCT5::CN';
const _duressLabel = 'VCT5::DURESS';
const _payloadMagic = 'V5PL';

const _pidReal = 0;
const _pidDecoy = 1;

final _kem = PqcKem.kyber768;

// ---- Public types ----

/// KDF / chunk parameters. Defaults are the OWASP Argon2id profile and a
/// 1 MiB chunk. Tests may pass smaller values; decryption always follows
/// the parameters recorded in the header.
class V5Params {
  final int memoryKib;
  final int iterations;
  final int parallelism;
  final int chunkSize;

  const V5Params({
    this.memoryKib = 19456,
    this.iterations = 2,
    this.parallelism = 1,
    this.chunkSize = 1 << 20,
  });
}

class V5Exception implements Exception {
  final String code;
  final bool duressTriggered;
  const V5Exception(this.code, {this.duressTriggered = false});
  @override
  String toString() => 'V5Exception($code)';
}

class V5EncryptResult {
  final String outputPath;
  final int outputSize;
  final bool usedDecoy;
  final bool usedDuress;
  final bool usedKem;
  final bool shreddedOriginal;
  const V5EncryptResult({
    required this.outputPath,
    required this.outputSize,
    this.usedDecoy = false,
    this.usedDuress = false,
    this.usedKem = false,
    this.shreddedOriginal = false,
  });
}

class V5DecryptResult {
  final String outputPath;
  final String originalName;
  final int outputSize;
  final bool isDecoy;
  final bool duressTriggered;
  const V5DecryptResult({
    required this.outputPath,
    required this.originalName,
    required this.outputSize,
    this.isDecoy = false,
    this.duressTriggered = false,
  });
}

typedef V5Progress = void Function(String message);

/// Minimal header metadata for the inspector / format detection.
class V5Prefix {
  final int chunkSize;
  final int realPlainLen;
  final int decoyPlainLen;
  final int argonMemKib;
  final int argonIters;
  final int argonPar;
  final int recipientCount;

  const V5Prefix({
    required this.chunkSize,
    required this.realPlainLen,
    required this.decoyPlainLen,
    required this.argonMemKib,
    required this.argonIters,
    required this.argonPar,
    required this.recipientCount,
  });

  int get headerLen =>
      _coreFixedLen + 2 * recipientCount * _slotLen + _headerMacLen;
}

bool isV5Magic(Uint8List prefix) {
  final m = utf8.encode(magicV5);
  if (prefix.length < m.length) return false;
  for (var i = 0; i < m.length; i++) {
    if (prefix[i] != m[i]) return false;
  }
  return true;
}

/// Parse the fixed 52-byte prefix. Returns null if the bytes are not a
/// well-formed V5 prefix (callers map that to CORRUPT/UNSUPPORTED_FORMAT).
V5Prefix? parseV5Prefix(Uint8List data) {
  if (data.length < _prefixLen || !isV5Magic(data)) return null;
  final ver = data[12];
  if (ver != v5Version) return null;
  final chunkSize = _rdU32(data, 14);
  final realLen = _rdU64(data, 18);
  final decoyLen = _rdU64(data, 26);
  final mem = _rdU32(data, 34);
  final iters = _rdU32(data, 38);
  final par = _rdU32(data, 42);
  final n = _rdU16(data, 46);
  if (chunkSize < _minChunkSize || chunkSize > _maxChunkSize) return null;
  if (realLen <= 0 || decoyLen <= 0 || realLen != decoyLen) return null;
  if (mem < _minArgonMem || mem > _maxArgonMem) return null;
  if (iters < _minArgonIters || iters > _maxArgonIters) return null;
  if (par < _minArgonPar || par > _maxArgonPar) return null;
  if (n > _maxRecipients) return null;
  return V5Prefix(
    chunkSize: chunkSize,
    realPlainLen: realLen,
    decoyPlainLen: decoyLen,
    argonMemKib: mem,
    argonIters: iters,
    argonPar: par,
    recipientCount: n,
  );
}

/// v3.0.3 (AI-01): true when [path] looks like a V5 container with at least
/// one ML-KEM recipient slot. Used by the GUI to show the one-time
/// key-path duress advisory for older hybrid containers.
bool v5HasRecipientSlots(String path) {
  try {
    if (vfs.lengthOf(path) < _prefixLen) return false;
    final p = parseV5Prefix(vfs.readPrefix(path, _prefixLen));
    return p != null && p.recipientCount > 0;
  } catch (_) {
    return false;
  }
}

// ---- Low-level helpers ----

Uint8List _secureBytes(int len) {
  final rng = Random.secure();
  final b = Uint8List(len);
  for (var i = 0; i < len; i++) {
    b[i] = rng.nextInt(256);
  }
  return b;
}

/// Cryptographically secure filler stream. v3.0.1 (AF-01): filler bodies
/// used to come from a 32-bit xorshift PRNG, which let anyone detect - and
/// forge - "no decoy configured" without a key. The keystream is now
/// AES-256-CTR keyed from the OS CSPRNG, so it is indistinguishable from
/// ciphertext at bulk speed (no per-byte Random.secure calls).
class _FillerStream {
  final FastAesCtr _ctr;
  _FillerStream() : _ctr = FastAesCtr(_secureBytes(32), _secureBytes(16));

  void fill(Uint8List out, int len) {
    _ctr.keystream(out, len);
  }
}

Future<Uint8List> _hmac(List<int> key, List<int> data) async {
  final mac = await Hmac.sha256().calculateMac(data, secretKey: SecretKey(key));
  return Uint8List.fromList(mac.bytes);
}

Future<Uint8List> _argon2id(String password, List<int> salt, V5Prefix p) =>
    _argon2idRaw(password, salt, p.argonMemKib, p.argonIters, p.argonPar);

Future<Uint8List> _argon2idRaw(
  String password,
  List<int> salt,
  int memKib,
  int iters,
  int par,
) async {
  final a = hashlib.Argon2(
    type: hashlib.Argon2Type.argon2id,
    memorySizeKB: memKib,
    iterations: iters,
    parallelism: par,
    hashLength: 32,
    salt: salt,
  );
  final d = a.convert(utf8.encode(password));
  return Uint8List.fromList(d.bytes);
}

Future<({Uint8List ct, Uint8List tag})> _gcmEncrypt(
  List<int> key,
  List<int> nonce,
  List<int> plain,
  List<int> aad,
) async {
  final g = FastAesGcm(key);
  final r = g.encrypt(plain, nonce, aad);
  return (ct: r.ct, tag: r.tag);
}

Future<Uint8List> _gcmDecrypt(
  List<int> key,
  List<int> nonce,
  List<int> ct,
  List<int> tag,
  List<int> aad,
) async {
  return FastAesGcm(key).decrypt(ct, tag, nonce, aad);
}

bool _constantTimeEq(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

void _addU16(BytesBuilder b, int v) {
  b.addByte(v & 0xFF);
  b.addByte((v >> 8) & 0xFF);
}

void _addU32(BytesBuilder b, int v) {
  for (var i = 0; i < 4; i++) {
    b.addByte((v >> (8 * i)) & 0xFF);
  }
}

void _addU64(BytesBuilder b, int v) {
  var x = v;
  for (var i = 0; i < 8; i++) {
    b.addByte(x & 0xFF);
    x = x ~/ 256;
  }
}

int _rdU16(Uint8List d, int o) => d[o] | (d[o + 1] << 8);

int _rdU32(Uint8List d, int o) =>
    d[o] | (d[o + 1] << 8) | (d[o + 2] << 16) | (d[o + 3] << 24);

/// Reads a u64 LE; returns -1 when the value exceeds [_maxLen] or cannot be
/// represented safely (web int is a double).
int _rdU64(Uint8List d, int o) {
  var v = 0;
  for (var i = 7; i >= 0; i--) {
    if (v > _maxLen) return -1;
    v = v * 256 + d[o + i];
  }
  if (v > _maxLen) return -1;
  return v;
}

List<int> _slotIndexBytes(int i) => [i & 0xFF, (i >> 8) & 0xFF];

List<int> _chunkAad(
  List<int> prefix,
  int pId,
  int index,
  int plainLen,
  bool isFinal,
  List<int> headerMac,
) {
  final b = BytesBuilder(copy: false);
  b.add(prefix);
  b.addByte(pId);
  _addU64(b, index);
  _addU32(b, plainLen);
  b.addByte(isFinal ? 1 : 0);
  b.add(headerMac);
  return b.takeBytes();
}

Future<Uint8List> _chunkKey(List<int> cek, int index) async {
  final b = BytesBuilder(copy: false)..add(utf8.encode(_ckLabel));
  _addU64(b, index);
  return _hmac(cek, b.takeBytes());
}

Future<Uint8List> _chunkNonce(
    List<int> cek, List<int> bodyNonce, int index) async {
  final b = BytesBuilder(copy: false)
    ..add(utf8.encode(_cnLabel))
    ..add(bodyNonce);
  _addU64(b, index);
  final mac = await _hmac(cek, b.takeBytes());
  return mac.sublist(0, _nonceLen);
}

List<int> _pwAad(List<int> prefix, int pId) {
  final b = BytesBuilder(copy: false)
    ..add(prefix)
    ..add(utf8.encode(_pwLabel))
    ..addByte(pId);
  return b.takeBytes();
}

List<int> _kwAad(List<int> prefix, int pId, int slot, List<int> kemCt) {
  final b = BytesBuilder(copy: false)
    ..add(prefix)
    ..add(utf8.encode(_kwLabel))
    ..addByte(pId);
  b.add(_slotIndexBytes(slot));
  b.add(kemCt);
  return b.takeBytes();
}

List<int> _kwKeyInput(int pId, int slot, List<int> kemCt) {
  final b = BytesBuilder(copy: false)
    ..add(utf8.encode(_kemLabel))
    ..addByte(pId);
  b.add(_slotIndexBytes(slot));
  b.add(kemCt);
  return b.takeBytes();
}

List<int> _hdrMacInput(int pId, List<int> headerCore) {
  final b = BytesBuilder(copy: false)
    ..add(utf8.encode(_hdrLabel))
    ..addByte(pId)
    ..add(headerCore);
  return b.takeBytes();
}

Future<Uint8List> _duressTag(String pw, List<int> salt, V5Prefix p) async {
  final key = await _argon2id(pw, salt, p);
  final b = BytesBuilder(copy: false)
    ..add(utf8.encode(_duressLabel))
    ..add(salt);
  return _hmac(key, b.takeBytes());
}

int _passwordChars(String s) => s.runes.length;

// ---- Payload assembly ----

Uint8List _payloadHeader(String name, int dataLen) {
  // v3.0.2 (AH-05): use the same UTF-8 boundary helper as the output-name
  // sanitiser instead of a separate, drift-prone copy.
  final nameBytes = utf8.encode(truncateUtf8(name, 0xFFFF));
  final b = BytesBuilder(copy: false)..add(utf8.encode(_payloadMagic));
  _addU16(b, nameBytes.length);
  b.add(nameBytes);
  _addU64(b, dataLen);
  return b.takeBytes();
}

/// Streams the V5 payload (header || file data || zero padding) in exact
/// chunk-size pieces without ever holding the whole file in memory.
class _PayloadSource {
  final List<int> header;
  final String? filePath;
  final int plainLen;
  final bool hashData;

  StreamIterator<List<int>>? _it;
  List<int>? _cur;
  int _curOff = 0;
  int _fileRemaining;
  int _headerPos = 0;
  final hashlib.BlockHashSink _hasher = hashlib.sha256.createSink();
  int hashed = 0;

  _PayloadSource({
    required this.header,
    required this.filePath,
    required int dataLen,
    required this.plainLen,
    this.hashData = false,
  }) : _fileRemaining = dataLen;

  Future<int> _fillFromFile(Uint8List dest, int destOff, int max) async {
    if (filePath == null || _fileRemaining <= 0 || max <= 0) return 0;
    _it ??= StreamIterator<List<int>>(vfs.readChunks(filePath!));
    var written = 0;
    while (written < max && _fileRemaining > 0) {
      if (_cur == null || _curOff >= _cur!.length) {
        if (!await _it!.moveNext()) {
          throw const V5Exception('IO_ERROR');
        }
        _cur = _it!.current;
        _curOff = 0;
        if (_cur!.isEmpty) continue;
      }
      final avail = _cur!.length - _curOff;
      var take = max - written;
      if (take > avail) take = avail;
      if (take > _fileRemaining) take = _fileRemaining;
      dest.setRange(
          destOff + written, destOff + written + take, _cur!, _curOff);
      if (hashData) {
        _hasher.add(_cur!, _curOff, _curOff + take);
        hashed += take;
      }
      _curOff += take;
      _fileRemaining -= take;
      written += take;
    }
    return written;
  }

  Future<Uint8List> nextChunk(int want, [Uint8List? reuse]) async {
    final out = reuse ?? Uint8List(want);
    if (reuse != null) out.fillRange(0, want, 0);
    var pos = 0;
    // 1) payload header
    if (_headerPos < header.length && pos < want) {
      final take = (header.length - _headerPos) < (want - pos)
          ? header.length - _headerPos
          : want - pos;
      out.setRange(pos, pos + take, header, _headerPos);
      _headerPos += take;
      pos += take;
    }
    // 2) file data
    if (pos < want) {
      pos += await _fillFromFile(out, pos, want - pos);
    }
    // 3) remaining bytes stay zero (padding)
    return reuse == null ? out : Uint8List.sublistView(out, 0, want);
  }

  Future<void> finish() async {
    await _it?.cancel();
    if (_fileRemaining != 0 || _headerPos != header.length) {
      throw const V5Exception('IO_ERROR');
    }
  }

  Uint8List? digest() => hashData ? _hasher.digest().bytes : null;
}

// ---- Encryption ----

Future<V5EncryptResult> v5EncryptFile(
  String filePath, {
  String? password,
  List<VctPublicKey> recipients = const [],
  String? decoyPassword,
  String? decoyFilePath,
  String? duressPassword,
  V5Params params = const V5Params(),
  String? outputPath,
  V5Progress? onProgress,
  bool shredOriginal = false,
}) async {
  final pw = password ?? '';
  final decoyPw = decoyPassword ?? '';
  final duressPw = duressPassword ?? '';
  final usePassword = pw.isNotEmpty;
  final useDecoy = decoyPw.isNotEmpty;
  final useDuress = duressPw.isNotEmpty;
  final useKem = recipients.isNotEmpty;

  if (!usePassword && !useKem) {
    throw const V5Exception('NO_UNLOCK_CHANNEL');
  }
  if (usePassword && _passwordChars(pw) < _minPasswordChars) {
    throw const V5Exception('PASSWORD_TOO_SHORT');
  }
  if (useDecoy) {
    // v3.0.1 (AF-11): a recipient private key always unlocks the real
    // partition, so combining recipients with a decoy would let anyone
    // holding the key bypass the decoy and reveal the real content.
    if (useKem) {
      throw const V5Exception('DECOY_WITH_RECIPIENTS');
    }
    if (_passwordChars(decoyPw) < _minPasswordChars) {
      throw const V5Exception('PASSWORD_TOO_SHORT');
    }
    if (decoyPw == pw) {
      throw const V5Exception('DECOY_PW_IDENTICAL');
    }
    if (decoyFilePath == null || decoyFilePath.isEmpty) {
      throw const V5Exception('DECOY_FILE_MISSING');
    }
  }
  if (useDuress) {
    // v3.0.2 (AH-03 / 补充-1): the duress tag is only checked on the password
    // path, so a recipient key would bypass it. Reject recipient + duress
    // outright instead of silently arming a trap that can never fire.
    if (useKem) {
      throw const V5Exception('DURESS_WITHOUT_PASSWORD');
    }
    if (_passwordChars(duressPw) < _minPasswordChars) {
      throw const V5Exception('PASSWORD_TOO_SHORT');
    }
    if (duressPw == pw || (useDecoy && duressPw == decoyPw)) {
      throw const V5Exception('DURESS_PW_IDENTICAL');
    }
  }
  if (params.memoryKib < _minArgonMem ||
      params.memoryKib > _maxArgonMem ||
      params.iterations < _minArgonIters ||
      params.iterations > _maxArgonIters ||
      params.parallelism < _minArgonPar ||
      params.parallelism > _maxArgonPar ||
      params.chunkSize < _minChunkSize ||
      params.chunkSize > _maxChunkSize) {
    throw const V5Exception('BAD_PARAMS');
  }
  if (recipients.length > _maxRecipients) {
    throw const V5Exception('TOO_MANY_RECIPIENTS');
  }
  if (outputPath != null && vfs.samePath(outputPath, filePath)) {
    throw const V5Exception('OUTPUT_SAME_AS_INPUT');
  }
  if (outputPath != null &&
      decoyFilePath != null &&
      vfs.samePath(outputPath, decoyFilePath)) {
    throw const V5Exception('OUTPUT_SAME_AS_INPUT');
  }

  final realLen = vfs.lengthOf(filePath);
  if (realLen <= 0) throw const V5Exception('EMPTY_FILE');
  if (realLen > _maxLen) throw const V5Exception('FILE_TOO_LARGE');
  final realName = p.basename(filePath);
  final realHdr = _payloadHeader(realName, realLen);
  final realPayloadLen = realHdr.length + realLen;
  if (realPayloadLen > _maxLen) throw const V5Exception('FILE_TOO_LARGE');

  int decoyLen = 0;
  Uint8List? decoyHdr;
  int decoyPayloadLen = 0;
  if (useDecoy) {
    decoyLen = vfs.lengthOf(decoyFilePath!);
    if (decoyLen <= 0) throw const V5Exception('DECOY_FILE_EMPTY');
    if (decoyLen > _maxLen) throw const V5Exception('FILE_TOO_LARGE');
    decoyHdr = _payloadHeader(p.basename(decoyFilePath), decoyLen);
    decoyPayloadLen = decoyHdr.length + decoyLen;
  }

  final plainLen =
      realPayloadLen > decoyPayloadLen ? realPayloadLen : decoyPayloadLen;
  if (plainLen > _maxLen) throw const V5Exception('FILE_TOO_LARGE');
  final chunkSize = params.chunkSize;
  final numChunks = (plainLen + chunkSize - 1) ~/ chunkSize;
  final bodyLen = plainLen + numChunks * _tagLen;
  final totalSize = _coreFixedLen +
      2 * recipients.length * _slotLen +
      _headerMacLen +
      2 * bodyLen;
  if (totalSize > _maxLen) throw const V5Exception('FILE_TOO_LARGE');

  final prefixBuilder = BytesBuilder(copy: false)
    ..add(utf8.encode(magicV5))
    ..addByte(v5Version)
    ..addByte(0); // flags
  _addU32(prefixBuilder, chunkSize);
  _addU64(prefixBuilder, plainLen);
  _addU64(prefixBuilder, plainLen); // decoy length always equals real length
  _addU32(prefixBuilder, params.memoryKib);
  _addU32(prefixBuilder, params.iterations);
  _addU32(prefixBuilder, params.parallelism);
  _addU16(prefixBuilder, recipients.length);
  _addU32(prefixBuilder, 0); // reserved
  final prefix = prefixBuilder.takeBytes();
  final prefixInfo = V5Prefix(
    chunkSize: chunkSize,
    realPlainLen: plainLen,
    decoyPlainLen: plainLen,
    argonMemKib: params.memoryKib,
    argonIters: params.iterations,
    argonPar: params.parallelism,
    recipientCount: recipients.length,
  );

  final realCek = _secureBytes(_cekLen);
  final decoyCek = useDecoy ? _secureBytes(_cekLen) : _secureBytes(_cekLen);
  final realPwSalt = _secureBytes(_saltLen);
  final realPwNonce = _secureBytes(_nonceLen);
  final decoyPwSalt = _secureBytes(_saltLen);
  final decoyPwNonce = _secureBytes(_nonceLen);
  final duressSalt = _secureBytes(_saltLen);
  final realBodyNonce = _secureBytes(_nonceLen);
  final decoyBodyNonce = _secureBytes(_nonceLen);

  onProgress?.call('DERIVING');
  Uint8List realWrap;
  Uint8List decoyWrap;
  if (usePassword) {
    final pwKey = await _argon2id(pw, realPwSalt, prefixInfo);
    final box = await _gcmEncrypt(
        pwKey, realPwNonce, realCek, _pwAad(prefix, _pidReal));
    realWrap = Uint8List.fromList([...box.ct, ...box.tag]);
  } else {
    realWrap = _secureBytes(_wrapLen);
  }
  if (useDecoy) {
    final pwKey = await _argon2id(decoyPw, decoyPwSalt, prefixInfo);
    final box = await _gcmEncrypt(
        pwKey, decoyPwNonce, decoyCek, _pwAad(prefix, _pidDecoy));
    decoyWrap = Uint8List.fromList([...box.ct, ...box.tag]);
  } else {
    decoyWrap = _secureBytes(_wrapLen);
  }

  Uint8List duressTag;
  if (useDuress) {
    duressTag = await _duressTag(duressPw, duressSalt, prefixInfo);
  } else {
    duressTag = _secureBytes(_macLen);
  }

  // Recipient slots.
  final realSlots = BytesBuilder(copy: false);
  final decoySlots = BytesBuilder(copy: false);
  for (var i = 0; i < recipients.length; i++) {
    realSlots
        .add(await _wrapSlot(recipients[i].ek, _pidReal, i, realCek, prefix));
    if (useDecoy) {
      decoySlots.add(
          await _wrapSlot(recipients[i].ek, _pidDecoy, i, decoyCek, prefix));
    } else {
      decoySlots.add(_secureBytes(_slotLen));
    }
  }

  // Header core (everything except the two trailing header MACs).
  final coreBuilder = BytesBuilder(copy: false)
    ..add(prefix)
    ..add(realPwSalt)
    ..add(realPwNonce)
    ..add(realWrap)
    ..add(decoyPwSalt)
    ..add(decoyPwNonce)
    ..add(decoyWrap)
    ..add(duressSalt)
    ..add(duressTag)
    ..add(realBodyNonce)
    ..add(decoyBodyNonce)
    ..add(realSlots.takeBytes())
    ..add(decoySlots.takeBytes());
  final headerCore = coreBuilder.takeBytes();
  final realHeaderMac =
      await _hmac(realCek, _hdrMacInput(_pidReal, headerCore));
  final decoyHeaderMac = useDecoy
      ? await _hmac(decoyCek, _hdrMacInput(_pidDecoy, headerCore))
      : _secureBytes(_macLen);

  final outPath =
      outputPath ?? await vfs.outputPathFor(_v5FileName(), filePath);
  final writer = vfs.openByteWriter(outPath);
  final realSource = _PayloadSource(
    header: realHdr,
    filePath: filePath,
    dataLen: realLen,
    plainLen: plainLen,
    hashData: shredOriginal,
  );
  _PayloadSource? decoySource;
  if (useDecoy) {
    decoySource = _PayloadSource(
      header: decoyHdr!,
      filePath: decoyFilePath,
      dataLen: decoyLen,
      plainLen: plainLen,
      hashData: shredOriginal,
    );
  }
  try {
    writer.add(headerCore);
    writer.add(realHeaderMac);
    writer.add(decoyHeaderMac);
    onProgress?.call('ENCRYPTING');
    await _encryptBody(
      writer: writer,
      cek: realCek,
      prefix: prefix,
      pId: _pidReal,
      bodyNonce: realBodyNonce,
      headerMac: realHeaderMac,
      source: realSource,
      plainLen: plainLen,
      chunkSize: chunkSize,
      numChunks: numChunks,
    );
    if (useDecoy) {
      onProgress?.call('ENCRYPTING_DECOY');
      await _encryptBody(
        writer: writer,
        cek: decoyCek,
        prefix: prefix,
        pId: _pidDecoy,
        bodyNonce: decoyBodyNonce,
        headerMac: decoyHeaderMac,
        source: decoySource!,
        plainLen: plainLen,
        chunkSize: chunkSize,
        numChunks: numChunks,
      );
    } else {
      // Equal-length filler: random bytes indistinguishable from ciphertext.
      await _writeRandomBody(writer, bodyLen);
    }
    await realSource.finish();
    await decoySource?.finish();
    await writer.close();
  } on VfsLimitException catch (e) {
    try {
      await writer.abort();
    } catch (_) {}
    throw V5Exception(e.code);
  } catch (e) {
    try {
      await writer.abort();
    } catch (_) {}
    rethrow;
  }

  var shredded = false;
  if (shredOriginal) {
    onProgress?.call('SHREDDING');
    bool? ok;
    try {
      final realOk = await _verifyWrittenBody(
        outPath,
        cek: realCek,
        pId: _pidReal,
        expectedLen: realLen,
        expectedSha: realSource.digest()!,
      );
      var decoyOk = true;
      if (useDecoy) {
        decoyOk = await _verifyWrittenBody(
          outPath,
          cek: decoyCek,
          pId: _pidDecoy,
          expectedLen: decoyLen,
          expectedSha: decoySource!.digest()!,
        );
      }
      ok = realOk && decoyOk;
    } catch (_) {
      ok = null;
    }
    if (ok != true) {
      if (ok == false) {
        try {
          vfs.deleteAt(outPath);
        } catch (_) {}
        throw const V5Exception('SHRED_VERIFY_FAILED');
      }
      throw const V5Exception('VERIFY_IO_ERROR');
    }
    await vfs.shredAt(filePath);
    // v3.0.1 (AF-15): the decoy source is just as sensitive as the real one;
    // leaving it on disk next to the container would reveal the pairing.
    if (useDecoy &&
        decoyFilePath != null &&
        !vfs.samePath(decoyFilePath, filePath)) {
      await vfs.shredAt(decoyFilePath);
    }
    shredded = true;
  }

  return V5EncryptResult(
    outputPath: outPath,
    outputSize: totalSize,
    usedDecoy: useDecoy,
    usedDuress: useDuress,
    usedKem: useKem,
    shreddedOriginal: shredded,
  );
}

String _v5FileName() {
  final r = Random.secure();
  final id = List.generate(
    16,
    (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return 'vct-$id.VCT';
}

Future<Uint8List> _wrapSlot(
  Uint8List ek,
  int pId,
  int slot,
  List<int> cek,
  List<int> prefix,
) async {
  final (kemCt, ss) = _kem.encapsulate(ek);
  final wrapKey = await _hmac(ss, _kwKeyInput(pId, slot, kemCt));
  final nonce = _secureBytes(_nonceLen);
  final aad = _kwAad(prefix, pId, slot, kemCt);
  final box = await _gcmEncrypt(wrapKey, nonce, cek, aad);
  final b = BytesBuilder(copy: false)
    ..add(kemCt)
    ..add(nonce)
    ..add(box.ct)
    ..add(box.tag);
  return b.takeBytes();
}

Future<void> _encryptBody({
  required vfs.ByteWriter writer,
  required List<int> cek,
  required List<int> prefix,
  required int pId,
  required List<int> bodyNonce,
  required List<int> headerMac,
  required _PayloadSource source,
  required int plainLen,
  required int chunkSize,
  required int numChunks,
}) async {
  // Reused per-chunk buffers: live memory stays at ~2 chunks regardless of
  // file size (no per-chunk allocation churn for the GC).
  final plainBuf = Uint8List(chunkSize);
  final ctBuf = Uint8List(chunkSize);
  final tagBuf = Uint8List(_tagLen);
  for (var i = 0; i < numChunks; i++) {
    final start = i * chunkSize;
    final remaining = plainLen - start;
    final len = remaining < chunkSize ? remaining : chunkSize;
    final plain = await source.nextChunk(len, plainBuf);
    final key = await _chunkKey(cek, i);
    final nonce = await _chunkNonce(cek, bodyNonce, i);
    final aad = _chunkAad(prefix, pId, i, len, i == numChunks - 1, headerMac);
    final g = FastAesGcm(key);
    final ctView =
        len == ctBuf.length ? ctBuf : Uint8List.sublistView(ctBuf, 0, len);
    g.encryptInto(plain, nonce, aad, ctView, tagBuf);
    writer.add(ctView);
    writer.add(tagBuf);
    // Keep the IOSink queue bounded before the buffers are reused.
    await writer.flush();
  }
}

Future<void> _writeRandomBody(vfs.ByteWriter writer, int bodyLen) async {
  final rng = _FillerStream();
  final buf = Uint8List(bodyLen > (1 << 20) ? (1 << 20) : bodyLen);
  var remaining = bodyLen;
  while (remaining > 0) {
    final n = remaining > buf.length ? buf.length : remaining;
    final view = n == buf.length ? buf : Uint8List.sublistView(buf, 0, n);
    rng.fill(view, n);
    writer.add(view);
    await writer.flush();
    remaining -= n;
  }
}

// ---- Header parsing / decryption ----

class _ParsedHeader {
  final Uint8List bytes;
  final Uint8List prefix;
  final V5Prefix info;
  final int headerLen;
  final int coreEnd;
  final int bodyLen;
  final int numChunks;
  final int fileSize;

  _ParsedHeader({
    required this.bytes,
    required this.prefix,
    required this.info,
    required this.headerLen,
    required this.coreEnd,
    required this.bodyLen,
    required this.numChunks,
    required this.fileSize,
  });

  Uint8List slice(int start, int len) =>
      Uint8List.fromList(bytes.sublist(start, start + len));

  Uint8List get headerCore => Uint8List.fromList(bytes.sublist(0, coreEnd));
  Uint8List get realHeaderMac => slice(coreEnd, _macLen);
  Uint8List get decoyHeaderMac => slice(coreEnd + _macLen, _macLen);

  // Fixed field offsets (see spec).
  Uint8List get realPwSalt => slice(52, _saltLen);
  Uint8List get realPwNonce => slice(68, _nonceLen);
  Uint8List get realPwWrap => slice(80, _wrapLen);
  Uint8List get decoyPwSalt => slice(128, _saltLen);
  Uint8List get decoyPwNonce => slice(144, _nonceLen);
  Uint8List get decoyPwWrap => slice(156, _wrapLen);
  Uint8List get duressSalt => slice(204, _saltLen);
  Uint8List get duressTag => slice(220, _macLen);
  Uint8List get realBodyNonce => slice(252, _nonceLen);
  Uint8List get decoyBodyNonce => slice(264, _nonceLen);

  int realSlotOff(int i) => _coreFixedLen + i * _slotLen;
  int decoySlotOff(int i) =>
      _coreFixedLen + (info.recipientCount + i) * _slotLen;
}

Future<_ParsedHeader> _readHeader(String path) async {
  final size = vfs.lengthOf(path);
  if (size < _prefixLen) throw const V5Exception('FILE_TOO_SMALL');
  final prefixBytes = vfs.readPrefix(path, _prefixLen);
  if (prefixBytes.length < _prefixLen || !isV5Magic(prefixBytes)) {
    throw const V5Exception('NOT_VCT');
  }
  final ver = prefixBytes[12];
  if (ver != v5Version) throw const V5Exception('UNSUPPORTED_FORMAT');
  final flags = prefixBytes[13];
  if (flags != 0) throw const V5Exception('UNSUPPORTED_FORMAT');
  final info = parseV5Prefix(prefixBytes);
  if (info == null) throw const V5Exception('CORRUPT');
  if (_rdU32(prefixBytes, 48) != 0) {
    throw const V5Exception('UNSUPPORTED_FORMAT');
  }
  final headerLen = info.headerLen;
  if (size < headerLen + 2 * _tagLen) {
    throw const V5Exception('FILE_TOO_SMALL');
  }
  final headerBytes = vfs.readPrefix(path, headerLen);
  if (headerBytes.length < headerLen) throw const V5Exception('CORRUPT');
  final plainLen = info.realPlainLen;
  final numChunks = (plainLen + info.chunkSize - 1) ~/ info.chunkSize;
  final bodyLen = plainLen + numChunks * _tagLen;
  final expected = headerLen + 2 * bodyLen;
  if (size < expected) throw const V5Exception('CORRUPT');
  if (size > expected) throw const V5Exception('TRAILING_DATA');
  return _ParsedHeader(
    bytes: headerBytes,
    prefix: Uint8List.fromList(prefixBytes),
    info: info,
    headerLen: headerLen,
    coreEnd: headerLen - _headerMacLen,
    bodyLen: bodyLen,
    numChunks: numChunks,
    fileSize: size,
  );
}

/// Extract the Argon2id parameters from a fixed-header slice without
/// validating anything else (v3.0.1, AF-12/AF-16). Returns null when the
/// slice is too short or the parameters exceed the decrypt-side cap, so the
/// caller can reject without running any expensive KDF.
(int, int, int)? _rawKdf(Uint8List fixed) {
  if (fixed.length < _coreFixedLen) return null;
  final mem = _rdU32(fixed, 34);
  final iters = _rdU32(fixed, 38);
  final par = _rdU32(fixed, 42);
  if (mem < _minArgonMem || mem > _maxArgonMem) return null;
  if (iters < _minArgonIters || iters > _maxArgonIters) return null;
  if (par < _minArgonPar || par > _maxArgonPar) return null;
  return (mem, iters, par);
}

/// Decrypt a V5 file with a password (real / decoy / duress all checked
/// with the same work).
Future<V5DecryptResult> v5DecryptPassword(
  String filePath,
  String password, {
  String? outputPath,
  V5Progress? onProgress,
}) async {
  if (outputPath != null && vfs.samePath(outputPath, filePath)) {
    throw const V5Exception('OUTPUT_SAME_AS_INPUT');
  }

  // Read the fixed 276-byte header window first (v3.0.1, AF-12): the duress
  // tag only depends on bytes that live here, so it can be checked before
  // structural validation. A one-byte append/truncation/flags change can no
  // longer disable the duress destruction.
  final size = vfs.lengthOf(filePath);
  final want = size < _coreFixedLen ? size : _coreFixedLen;
  final fixed = want > 0 ? vfs.readPrefix(filePath, want) : Uint8List(0);
  if (fixed.length < _prefixLen) {
    throw const V5Exception('FILE_TOO_SMALL');
  }
  if (!isV5Magic(Uint8List.fromList(fixed.sublist(0, 12)))) {
    throw const V5Exception('NOT_VCT');
  }
  final kdf = _rawKdf(fixed);
  if (kdf == null) {
    // Shorter than the fixed header or KDF parameters outside the practical
    // cap: let the strict reader reject it without Argon2id work (AF-16).
    await _readHeader(filePath);
    throw const V5Exception('CORRUPT');
  }
  final (mem, iters, par) = kdf;
  final realPwSalt = Uint8List.fromList(fixed.sublist(52, 68));
  final decoyPwSalt = Uint8List.fromList(fixed.sublist(128, 144));
  final duressSalt = Uint8List.fromList(fixed.sublist(204, 220));
  final duressTag = Uint8List.fromList(fixed.sublist(220, 252));

  onProgress?.call('DERIVING');

  // Uniform 3-way work: three Argon2id derivations regardless of which
  // (if any) matches.
  final realKey = await _argon2idRaw(password, realPwSalt, mem, iters, par);
  final decoyKey = await _argon2idRaw(password, decoyPwSalt, mem, iters, par);
  final duressKey = await _argon2idRaw(password, duressSalt, mem, iters, par);

  // Duress check runs before strict header/length validation (AF-12).
  final duressInput = BytesBuilder(copy: false)
    ..add(utf8.encode(_duressLabel))
    ..add(duressSalt);
  final duressComputed = await _hmac(duressKey, duressInput.takeBytes());
  if (_constantTimeEq(duressComputed, duressTag)) {
    await vfs.shredAt(filePath, quick: true);
    throw const V5Exception('WRONG_PASSWORD', duressTriggered: true);
  }

  final h = await _readHeader(filePath);
  onProgress?.call('VERIFYING');

  // Real password wrap + header MAC.
  Uint8List? realCek;
  var realOk = false;
  try {
    final wrapCt = h.realPwWrap.sublist(0, _cekLen);
    final wrapTag = h.realPwWrap.sublist(_cekLen);
    final cek = await _gcmDecrypt(
        realKey, h.realPwNonce, wrapCt, wrapTag, _pwAad(h.prefix, _pidReal));
    final mac = await _hmac(cek, _hdrMacInput(_pidReal, h.headerCore));
    if (_constantTimeEq(mac, h.realHeaderMac)) {
      realCek = cek;
      realOk = true;
    }
  } catch (_) {}

  Uint8List? decoyCek;
  var decoyOk = false;
  try {
    final wrapCt = h.decoyPwWrap.sublist(0, _cekLen);
    final wrapTag = h.decoyPwWrap.sublist(_cekLen);
    final cek = await _gcmDecrypt(
        decoyKey, h.decoyPwNonce, wrapCt, wrapTag, _pwAad(h.prefix, _pidDecoy));
    final mac = await _hmac(cek, _hdrMacInput(_pidDecoy, h.headerCore));
    if (_constantTimeEq(mac, h.decoyHeaderMac)) {
      decoyCek = cek;
      decoyOk = true;
    }
  } catch (_) {}

  if (realOk) {
    onProgress?.call('VERIFIED');
    onProgress?.call('DECRYPTING');
    return _decryptBody(
      filePath,
      h,
      cek: realCek!,
      pId: _pidReal,
      headerMac: h.realHeaderMac,
      bodyNonce: h.realBodyNonce,
      outputPath: outputPath,
      isDecoy: false,
      onProgress: onProgress,
    );
  }
  if (decoyOk) {
    onProgress?.call('VERIFIED');
    onProgress?.call('DECRYPTING');
    return _decryptBody(
      filePath,
      h,
      cek: decoyCek!,
      pId: _pidDecoy,
      headerMac: h.decoyHeaderMac,
      bodyNonce: h.decoyBodyNonce,
      outputPath: outputPath,
      isDecoy: true,
      onProgress: onProgress,
    );
  }
  throw const V5Exception('WRONG_PASSWORD');
}

/// Decrypt a V5 file with a recipient private key (tries every real slot,
/// then every decoy slot).
Future<V5DecryptResult> v5DecryptKey(
  String filePath,
  VctPrivateKey privateKey, {
  String? outputPath,
  V5Progress? onProgress,
}) async {
  if (outputPath != null && vfs.samePath(outputPath, filePath)) {
    throw const V5Exception('OUTPUT_SAME_AS_INPUT');
  }
  final h = await _readHeader(filePath);
  final n = h.info.recipientCount;
  if (n == 0) throw const V5Exception('KEY_NOT_APPLICABLE');
  if (privateKey.dk.length != 2400) {
    throw const V5Exception('BAD_KEY_FILE');
  }
  onProgress?.call('VERIFYING');

  // v3.0.1 (AF-05c): scan every slot in both partitions without returning
  // early, so decryption time does not reveal which slot index matched or
  // whether the match was real vs decoy.
  Uint8List? foundCek;
  var foundPid = _pidReal;
  Uint8List? foundMac;
  Uint8List? foundBodyNonce;
  for (var pId = 0; pId < 2; pId++) {
    final expectedMac = pId == 0 ? h.realHeaderMac : h.decoyHeaderMac;
    for (var i = 0; i < n; i++) {
      final off = pId == 0 ? h.realSlotOff(i) : h.decoySlotOff(i);
      final slot = h.bytes.sublist(off, off + _slotLen);
      final kemCt = Uint8List.fromList(slot.sublist(0, _kemCtLen));
      Uint8List cek;
      try {
        final ss = _kem.decapsulate(privateKey.dk, kemCt);
        final wrapKey = await _hmac(ss, _kwKeyInput(pId, i, kemCt));
        final nonce = slot.sublist(_kemCtLen, _kemCtLen + _nonceLen);
        final ct = slot.sublist(
            _kemCtLen + _nonceLen, _kemCtLen + _nonceLen + _cekLen);
        final tag = slot.sublist(_kemCtLen + _nonceLen + _cekLen);
        cek = await _gcmDecrypt(
            wrapKey, nonce, ct, tag, _kwAad(h.prefix, pId, i, kemCt));
      } catch (_) {
        continue;
      }
      final mac = await _hmac(cek, _hdrMacInput(pId, h.headerCore));
      if (!_constantTimeEq(mac, expectedMac)) continue;
      if (foundCek == null) {
        foundCek = cek;
        foundPid = pId;
        foundMac = expectedMac;
        foundBodyNonce = pId == 0 ? h.realBodyNonce : h.decoyBodyNonce;
      }
    }
  }
  if (foundCek == null) {
    throw const V5Exception('KEY_NOT_APPLICABLE');
  }
  onProgress?.call('VERIFIED');
  onProgress?.call('DECRYPTING');
  return _decryptBody(
    filePath,
    h,
    cek: foundCek,
    pId: foundPid,
    headerMac: foundMac!,
    bodyNonce: foundBodyNonce!,
    outputPath: outputPath,
    isDecoy: foundPid == _pidDecoy,
    onProgress: onProgress,
  );
}

/// Sequential reader over the file bytes starting at [skip].
class _RangeReader {
  final StreamIterator<List<int>> _it;
  List<int>? _cur;
  int _curOff = 0;

  _RangeReader(this._it);

  Future<bool> _advance() async {
    while (_cur == null || _curOff >= _cur!.length) {
      if (!await _it.moveNext()) {
        return false;
      }
      _cur = _it.current;
      _curOff = 0;
    }
    return true;
  }

  Future<void> skip(int n) async {
    var remaining = n;
    while (remaining > 0) {
      if (!await _advance()) throw const V5Exception('CORRUPT');
      final avail = _cur!.length - _curOff;
      final take = avail < remaining ? avail : remaining;
      _curOff += take;
      remaining -= take;
    }
  }

  Future<Uint8List> readExact(int n) async {
    final out = Uint8List(n);
    await readExactInto(n, out);
    return out;
  }

  Future<void> readExactInto(int n, Uint8List out) async {
    var pos = 0;
    while (pos < n) {
      if (!await _advance()) throw const V5Exception('CORRUPT');
      final avail = _cur!.length - _curOff;
      final take = (n - pos) < avail ? (n - pos) : avail;
      out.setRange(pos, pos + take, _cur!, _curOff);
      _curOff += take;
      pos += take;
    }
  }

  Future<void> cancel() async {
    try {
      await _it.cancel();
    } catch (_) {}
  }
}

class _BodyDecryptor {
  final _ParsedHeader h;
  final List<int> cek;
  final int pId;
  final List<int> headerMac;
  final List<int> bodyNonce;
  final _RangeReader reader;

  _BodyDecryptor({
    required this.h,
    required this.cek,
    required this.pId,
    required this.headerMac,
    required this.bodyNonce,
    required this.reader,
  });

  Future<Uint8List> nextChunk(int index, int plainLen, bool isFinal) async {
    final ctBuf = Uint8List(plainLen + _tagLen);
    final plainBuf = Uint8List(plainLen);
    return nextChunkInto(index, plainLen, isFinal, ctBuf, plainBuf);
  }

  Future<Uint8List> nextChunkInto(
    int index,
    int plainLen,
    bool isFinal,
    Uint8List ctBuf,
    Uint8List plainBuf,
  ) async {
    await reader.readExactInto(plainLen + _tagLen, ctBuf);
    final body = Uint8List.sublistView(ctBuf, 0, plainLen);
    final tag = Uint8List.sublistView(ctBuf, plainLen, plainLen + _tagLen);
    final key = await _chunkKey(cek, index);
    final nonce = await _chunkNonce(cek, bodyNonce, index);
    final aad = _chunkAad(h.prefix, pId, index, plainLen, isFinal, headerMac);
    try {
      FastAesGcm(key).decryptInto(body, tag, nonce, aad, plainBuf);
      return Uint8List.sublistView(plainBuf, 0, plainLen);
    } on GcmAuthError {
      throw const V5Exception('CORRUPT');
    } catch (_) {
      throw const V5Exception('CORRUPT');
    }
  }
}

Future<V5DecryptResult> _decryptBody(
  String filePath,
  _ParsedHeader h, {
  required List<int> cek,
  required int pId,
  required List<int> headerMac,
  required List<int> bodyNonce,
  String? outputPath,
  required bool isDecoy,
  V5Progress? onProgress,
}) async {
  final reader =
      _RangeReader(StreamIterator<List<int>>(vfs.readChunks(filePath)));
  final bodyOffset = h.headerLen + (pId == _pidReal ? 0 : h.bodyLen);
  vfs.ByteWriter? writer;
  var ok = false;
  try {
    await reader.skip(bodyOffset);
    final dec = _BodyDecryptor(
      h: h,
      cek: cek,
      pId: pId,
      headerMac: headerMac,
      bodyNonce: bodyNonce,
      reader: reader,
    );

    final pending = <int>[];
    var pendingOff = 0;
    int? totalHeader;
    String? origName;
    int? dataLen;
    String? resolvedOut;
    var dataWritten = 0;
    var paddingChecked = 0;

    final ctBuf = Uint8List(h.info.chunkSize + _tagLen);
    final plainBuf = Uint8List(h.info.chunkSize);
    for (var i = 0; i < h.numChunks; i++) {
      final start = i * h.info.chunkSize;
      final remaining = h.info.realPlainLen - start;
      final len = remaining < h.info.chunkSize ? remaining : h.info.chunkSize;
      final plain = await dec.nextChunkInto(
          i, len, i == h.numChunks - 1, ctBuf, plainBuf);

      if (writer != null) {
        // Fast path: header already parsed, write straight from the chunk.
        var pos = 0;
        final remainingData = dataLen! - dataWritten;
        if (remainingData > 0) {
          final take =
              remainingData < plain.length ? remainingData : plain.length;
          writer.add(Uint8List.sublistView(plain, 0, take));
          dataWritten += take;
          pos = take;
        }
        while (pos < plain.length) {
          if (plain[pos++] != 0) throw const V5Exception('CORRUPT');
          paddingChecked++;
        }
        await writer.flush();
        continue;
      }

      pending.addAll(plain);

      // Parse the payload header as far as the buffered bytes allow.
      if (totalHeader == null && pending.length - pendingOff >= 4) {
        if (pending[pendingOff] != 0x56 ||
            pending[pendingOff + 1] != 0x35 ||
            pending[pendingOff + 2] != 0x50 ||
            pending[pendingOff + 3] != 0x4C) {
          throw const V5Exception('CORRUPT');
        }
      }
      if (totalHeader == null && pending.length - pendingOff >= 6) {
        final nameLen =
            pending[pendingOff + 4] | (pending[pendingOff + 5] << 8);
        totalHeader = 14 + nameLen;
        if (totalHeader > h.info.realPlainLen) {
          throw const V5Exception('CORRUPT');
        }
      }
      if (origName == null &&
          totalHeader != null &&
          pending.length - pendingOff >= totalHeader) {
        final base = pendingOff;
        final nameLen = pending[base + 4] | (pending[base + 5] << 8);
        try {
          origName = utf8.decode(pending.sublist(base + 6, base + 6 + nameLen));
        } catch (_) {
          throw const V5Exception('CORRUPT');
        }
        final dlBytes = Uint8List.fromList(
            pending.sublist(base + 6 + nameLen, base + 6 + nameLen + 8));
        final dl = _rdU64(dlBytes, 0);
        if (dl <= 0 || dl > h.info.realPlainLen - totalHeader) {
          throw const V5Exception('CORRUPT');
        }
        dataLen = dl;
        pendingOff = base + totalHeader;
        final safe = sanitizeFileName(origName);
        resolvedOut = outputPath ?? await vfs.outputPathFor(safe, filePath);
        writer = vfs.openByteWriter(resolvedOut);
      }

      if (writer != null && pendingOff < pending.length) {
        var avail = pending.length - pendingOff;
        final remainingData = dataLen! - dataWritten;
        if (remainingData > 0) {
          final take = remainingData < avail ? remainingData : avail;
          writer.add(pending.sublist(pendingOff, pendingOff + take));
          dataWritten += take;
          pendingOff += take;
          avail -= take;
        }
        while (pendingOff < pending.length) {
          if (pending[pendingOff++] != 0) {
            throw const V5Exception('CORRUPT');
          }
          paddingChecked++;
        }
      }
      if (writer != null) {
        pending.clear();
        pendingOff = 0;
        await writer.flush();
      }
    }
    if (writer == null ||
        origName == null ||
        totalHeader == null ||
        dataLen == null ||
        dataWritten != dataLen) {
      throw const V5Exception('CORRUPT');
    }
    final expectedPadding = h.info.realPlainLen - totalHeader - dataLen;
    if (paddingChecked != expectedPadding) {
      throw const V5Exception('CORRUPT');
    }
    await writer.close();
    ok = true;
    return V5DecryptResult(
      outputPath: resolvedOut!,
      originalName: sanitizeFileName(origName),
      outputSize: dataLen,
      isDecoy: isDecoy,
    );
  } on VfsLimitException catch (e) {
    throw V5Exception(e.code);
  } finally {
    await reader.cancel();
    if (!ok) {
      try {
        await writer?.abort();
      } catch (_) {}
    }
  }
}

// ---- Verification (self-check before shredding the original) ----

Future<bool> _verifyWrittenBody(
  String outPath, {
  required List<int> cek,
  required int pId,
  required int expectedLen,
  required Uint8List expectedSha,
}) async {
  final h = await _readHeader(outPath);
  final headerMac = pId == _pidReal ? h.realHeaderMac : h.decoyHeaderMac;
  final bodyNonce = pId == _pidReal ? h.realBodyNonce : h.decoyBodyNonce;
  final reader =
      _RangeReader(StreamIterator<List<int>>(vfs.readChunks(outPath)));
  try {
    await reader.skip(h.headerLen + (pId == _pidReal ? 0 : h.bodyLen));
    final dec = _BodyDecryptor(
      h: h,
      cek: cek,
      pId: pId,
      headerMac: headerMac,
      bodyNonce: bodyNonce,
      reader: reader,
    );
    final hasher = hashlib.sha256.createSink();
    final hdrBuf = <int>[];
    int? totalHeader;
    int? dataLen;
    var dataHashed = 0;
    var okPadding = true;

    void consume(Uint8List chunk) {
      var pos = 0;
      if (totalHeader == null) {
        while (totalHeader == null && pos < chunk.length) {
          hdrBuf.add(chunk[pos++]);
          if (hdrBuf.length == 4 &&
              String.fromCharCodes(hdrBuf) != _payloadMagic) {
            throw const V5Exception('CORRUPT');
          }
          if (hdrBuf.length == 6) {
            final nameLen = hdrBuf[4] | (hdrBuf[5] << 8);
            totalHeader = 4 + 2 + nameLen + 8;
          }
        }
      }
      if (totalHeader != null && dataLen == null && pos < chunk.length) {
        while (hdrBuf.length < totalHeader! && pos < chunk.length) {
          hdrBuf.add(chunk[pos++]);
        }
        if (hdrBuf.length == totalHeader) {
          final nameLen = hdrBuf[4] | (hdrBuf[5] << 8);
          dataLen = _rdU64(
              Uint8List.fromList(hdrBuf.sublist(6 + nameLen, 6 + nameLen + 8)),
              0);
          if (dataLen! < 0) throw const V5Exception('CORRUPT');
        }
      }
      if (dataLen != null && pos < chunk.length) {
        final remainingData = dataLen! - dataHashed;
        if (remainingData > 0) {
          final take = remainingData < (chunk.length - pos)
              ? remainingData
              : (chunk.length - pos);
          hasher.add(chunk, pos, pos + take);
          dataHashed += take;
          pos += take;
        }
        while (pos < chunk.length) {
          if (chunk[pos++] != 0) okPadding = false;
        }
      }
    }

    final ctBuf = Uint8List(h.info.chunkSize + _tagLen);
    final plainBuf = Uint8List(h.info.chunkSize);
    for (var i = 0; i < h.numChunks; i++) {
      final start = i * h.info.chunkSize;
      final remaining = h.info.realPlainLen - start;
      final len = remaining < h.info.chunkSize ? remaining : h.info.chunkSize;
      final plain = await dec.nextChunkInto(
          i, len, i == h.numChunks - 1, ctBuf, plainBuf);
      consume(plain);
    }
    if (!okPadding || dataLen != expectedLen || dataHashed != expectedLen) {
      return false;
    }
    return _constantTimeEq(hasher.digest().bytes, expectedSha);
  } finally {
    await reader.cancel();
  }
}
