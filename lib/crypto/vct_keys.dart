/// VCTCrypt - key pair containers for the hybrid ML-KEM mode (v1.6.0)
///
/// Two container types (both plain files the user can move/share):
///
///   .vctpub  PUBLIC key ("recipient key") - not secret, share it with
///            anyone who should be able to encrypt files TO you.
///
///   .vctkey  PRIVATE key - ALWAYS stored password-wrapped. The wrap
///            password only protects the key FILE; it is unrelated to
///            any .VCT file password. Losing it loses every file that
///            was encrypted to this key.
///
/// Layouts (ML-KEM-768 only in v1.6.0, kpar byte reserved for 512/1024):
///
///   public:  [magic 8 "VCTKEY1\0"] [type 0x01] [kpar 0x03]
///            [name_len 2 LE] [name UTF-8] [ek 1184]
///
///   private: [magic 8] [type 0x02] [kpar 0x04] [name_len 2] [name]
///            [salt 48] [nonce 12] [ct 2400] [tag 16]
///            wrap = AES-256-GCM(PBKDF2("pw::VCTKEY", salt, 600000, 32))
///            AAD = the whole header above (v2.6.0; kpar 0x03 = old layout)
///
/// All parsing is strict: bad magic, wrong type byte, unknown parameter
/// set or truncated key material is rejected.

import 'dart:convert';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import '../platform/vfs.dart' as vfs;
import 'vendor/mlkem/mlkem.dart';

// ---- Constants ----
const keyMagic = 'VCTKEY1\x00'; // 8 bytes
const _magicLen = 8;
const keyTypePublic = 0x01;
const keyTypePrivate = 0x02;
const kparMlKem768 = 0x03;

/// v2.6.0 (V-14): private containers written by this version use kpar=0x04
/// and authenticate the whole plaintext header (including the display
/// name) as AES-GCM AAD. kpar=0x03 private containers from older releases
/// are still accepted (unauthenticated name, legacy layout).
const kparMlKem768Authed = 0x04;

/// v3.0.0: private containers whose wrapping key is held by the OS keychain
/// (Keychain / Android Keystore / libsecret) instead of a user password.
/// Layout: [magic 8][type 0x02][kpar 0x05][name_len u16][name]
///         [id_len u16][id][nonce 12][ct 2400][tag 16]
/// AAD = the header up to and including [id]. The device key itself never
/// leaves the OS secure store.
const kparKeychain = 0x05;
const _maxKeychainId = 64;

const _ekLen = 1184; // ML-KEM-768 public key
const _dkLen = 2400; // ML-KEM-768 private key
const _saltLen = 48;
const _nonceLen = 12;
const _tagLen = 16;
const _wrapIters = 600000;
const _maxName = 200;

/// v2.6.0 (V-14): the wrap password protects a long-term ML-KEM-768
/// private key, so it gets the same 8-character (rune-counted) floor as
/// file passwords instead of accepting "" or "1".
const _minWrapPasswordChars = 8;

final _kem = PqcKem.kyber768;
final _rng = Random.secure();

// ---- Errors ----
/// Caller-facing error codes (mapped by the UI).
const errBadKeyFile = 'BAD_KEY_FILE';
const errWrongKeyPassword = 'WRONG_KEY_PASSWORD';
const errUnsupportedKeyParams = 'UNSUPPORTED_KEY_PARAMS';
const errWeakKeyPassword = 'WEAK_KEY_PASSWORD';

/// Thrown by parsers with one of the err* codes above.
class KeyFileException implements Exception {
  final String code;
  const KeyFileException(this.code);
  @override
  String toString() => 'KeyFileException($code)';
}

// ---- Public key ----

class VctPublicKey {
  final String name;
  final Uint8List ek;

  const VctPublicKey({required this.name, required this.ek});

  /// Short display id ("A1B2C3D4E5F60718" style hex) taken from the first
  /// 8 bytes of the key itself - enough to eyeball-match two exports.
  /// v2.5.0 (M6): 64 bits instead of 32, so a collision needs ~2^32 keys.
  String get fingerprint {
    final b = ek.sublist(0, 8);
    return b
        .map((x) => x.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
  }

  Uint8List serialize() {
    final nameBytes = utf8.encode(name);
    if (nameBytes.isEmpty || nameBytes.length > _maxName) {
      throw const KeyFileException(errBadKeyFile);
    }
    final out = BytesBuilder();
    out.add(utf8.encode(keyMagic));
    out.addByte(keyTypePublic);
    out.addByte(kparMlKem768);
    out.addByte(nameBytes.length & 0xFF);
    out.addByte((nameBytes.length >> 8) & 0xFF);
    out.add(nameBytes);
    out.add(ek);
    return out.toBytes();
  }

  /// Strict parse of a .vctpub container.
  static VctPublicKey parse(Uint8List data) {
    final kpar = _checkContainerHeader(data, keyTypePublic);
    // Public containers never carry the authenticated-header kpar; if one
    // shows up it is not a public key this version understands.
    if (kpar != kparMlKem768) {
      throw const KeyFileException(errUnsupportedKeyParams);
    }
    final nameLen = data[_magicLen + 2] | (data[_magicLen + 3] << 8);
    // v2.7.6 (audit Y-04): cap the display name; v2.7.7 (Z-11): a legacy
    // empty name (nameLen == 0, pre-v2.6 files) must NOT be rejected as a
    // corrupt container — _safeKeyName replaces an empty result with 'key'.
    if (nameLen > _maxName) {
      throw const KeyFileException(errBadKeyFile);
    }
    final nameEnd = _magicLen + 4 + nameLen;
    if (nameEnd + _ekLen != data.length) {
      throw const KeyFileException(errBadKeyFile);
    }
    String name;
    try {
      name = utf8.decode(data.sublist(_magicLen + 4, nameEnd));
    } catch (_) {
      throw const KeyFileException(errBadKeyFile);
    }
    return VctPublicKey(
      name: _safeKeyName(name),
      ek: Uint8List.fromList(data.sublist(nameEnd)),
    );
  }
}

/// v2.7.5 (audit X-10): the display name comes from an attacker-writable
/// file. Strip bidi overrides, zero-width characters, control bytes and
/// path separators before it reaches the recipient dialog or key list.
String _safeKeyName(String raw) {
  final out = StringBuffer();
  var lastDot = false;
  for (final r in raw.runes) {
    if ((r >= 0x202A && r <= 0x202E) ||
        (r >= 0x2066 && r <= 0x2069) ||
        (r >= 0x200B && r <= 0x200F) ||
        r == 0xFEFF ||
        r < 0x20 ||
        r == 0x7F ||
        r == 0x2F ||
        r == 0x5C) {
      continue;
    }
    if (r == 0x2E) {
      if (lastDot) continue;
      lastDot = true;
    } else {
      lastDot = false;
    }
    out.writeCharCode(r);
  }
  var name = out.toString().trim();
  if (name.isEmpty || name == '.' || name == '..') name = 'key';
  // v2.7.6 (audit Y-07): serialise() limits the name to _maxName UTF-8
  // BYTES, not UTF-16 code units. Truncating 120 code units let 120 Han
  // characters (360 bytes) through, so re-exporting threw BAD_KEY_FILE,
  // and "…emoji" could be cut into a lone high surrogate.
  final buf = StringBuffer();
  var used = 0;
  for (final r in name.runes) {
    final bytes = utf8.encode(String.fromCharCode(r)).length;
    if (used + bytes > _maxName) break;
    buf.writeCharCode(r);
    used += bytes;
  }
  name = buf.toString();
  if (name.isEmpty) name = 'key';
  // v2.8.0 (self-found): Windows refuses names that end in '.' or ' ', and
  // treats CON / PRN / AUX / NUL / COM1-9 / LPT1-9 (with any extension) as
  // devices. A key file with such a name could not be created there.
  while (name.endsWith('.') || name.endsWith(' ')) {
    name = name.substring(0, name.length - 1);
    if (name.isEmpty) {
      name = 'key';
      break;
    }
  }
  if (RegExp(r'^(CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|COM[1-9]|LPT[1-9])$')
      .hasMatch(name.split('.').first.toUpperCase())) {
    name = '_$name';
  }
  return name;
}

// ---- Private key (password-wrapped container) ----

class VctPrivateKey {
  final String name;
  final Uint8List dk;

  const VctPrivateKey({required this.name, required this.dk});

  /// The matching public key is embedded verbatim inside dk:
  /// dk = s(1152) || ek(1184) || H(ek)(32) || z(32)  for ML-KEM-768.
  VctPublicKey get publicKey => VctPublicKey(
        name: name,
        ek: Uint8List.fromList(dk.sublist(1152, 1152 + _ekLen)),
      );

  /// Wrap [dk] with [password] and serialize the container.
  ///
  /// v2.6.0 (V-14): the container header - including the display name -
  /// is authenticated as GCM AAD, so flipping "Bob" to "Eve" now fails to
  /// decrypt instead of relabelling somebody else's key. A wrapping
  /// password shorter than [_minWrapPasswordChars] is rejected: this file
  /// holds the long-term private key, losing it loses every file
  /// encrypted to the matching public key.
  Future<Uint8List> serializeWrapped(String password) async {
    if (password.runes.length < _minWrapPasswordChars) {
      throw const KeyFileException(errWeakKeyPassword);
    }
    final nameBytes = utf8.encode(name);
    if (nameBytes.isEmpty || nameBytes.length > _maxName) {
      throw const KeyFileException(errBadKeyFile);
    }
    final header = BytesBuilder()
      ..add(utf8.encode(keyMagic))
      ..addByte(keyTypePrivate)
      ..addByte(kparMlKem768Authed)
      ..addByte(nameBytes.length & 0xFF)
      ..addByte((nameBytes.length >> 8) & 0xFF)
      ..add(nameBytes);
    final headerBytes = header.toBytes();

    final salt = _secureBytes(_saltLen);
    final nonce = _secureBytes(_nonceLen);

    final wrap = await _pbkdf2('${password}::VCTKEY', salt, 32);
    final box = await _gcmEncrypt(wrap, nonce, dk, aad: headerBytes);

    final out = BytesBuilder()
      ..add(headerBytes)
      ..add(salt)
      ..add(nonce)
      ..add(box.cipherText)
      ..add(box.mac);
    return out.toBytes();
  }

  /// v3.0.0: wrap [dk] with a random device key held in the OS keychain
  /// (keyed by [id]) and serialize the kpar 0x05 container.
  Future<Uint8List> serializeKeychain(String id, List<int> deviceKey) async {
    if (deviceKey.length != 32) {
      throw const KeyFileException(errBadKeyFile);
    }
    final nameBytes = utf8.encode(name);
    final idBytes = utf8.encode(id);
    if (nameBytes.isEmpty ||
        nameBytes.length > _maxName ||
        idBytes.isEmpty ||
        idBytes.length > _maxKeychainId) {
      throw const KeyFileException(errBadKeyFile);
    }
    final header = BytesBuilder()
      ..add(utf8.encode(keyMagic))
      ..addByte(keyTypePrivate)
      ..addByte(kparKeychain)
      ..addByte(nameBytes.length & 0xFF)
      ..addByte((nameBytes.length >> 8) & 0xFF)
      ..add(nameBytes)
      ..addByte(idBytes.length & 0xFF)
      ..addByte((idBytes.length >> 8) & 0xFF)
      ..add(idBytes);
    final headerBytes = header.toBytes();
    final nonce = _secureBytes(_nonceLen);
    final box = await _gcmEncrypt(deviceKey, nonce, dk, aad: headerBytes);
    final out = BytesBuilder()
      ..add(headerBytes)
      ..add(nonce)
      ..add(box.cipherText)
      ..add(box.mac);
    return out.toBytes();
  }

  /// v3.0.0: unwrap a kpar 0x05 keychain container with its device key.
  static Future<VctPrivateKey> parseKeychain(
      Uint8List data, List<int> deviceKey) async {
    final parsed = _parseKeychainHeader(data);
    if (deviceKey.length != 32) {
      throw const KeyFileException(errBadKeyFile);
    }
    var pos = parsed.bodyStart;
    final nonce = Uint8List.sublistView(data, pos, pos + _nonceLen);
    pos += _nonceLen;
    final ct = Uint8List.sublistView(data, pos, pos + _dkLen);
    pos += _dkLen;
    final tag = Uint8List.sublistView(data, pos, pos + _tagLen);
    final aad = data.sublist(0, parsed.bodyStart);
    try {
      final dk = await _gcmDecrypt(deviceKey, nonce, ct, tag, aad: aad);
      return VctPrivateKey(name: parsed.name, dk: dk);
    } on SecretBoxAuthenticationError {
      throw const KeyFileException(errWrongKeyPassword);
    }
  }

  /// Unwrap a .vctkey container. Throws [KeyFileException] with
  /// errWrongKeyPassword when the password does not match.
  static Future<VctPrivateKey> parseWrapped(
      Uint8List data, String password) async {
    final kpar = _checkContainerHeader(data, keyTypePrivate);
    final nameLen = data[_magicLen + 2] | (data[_magicLen + 3] << 8);
    // v2.7.6 (audit Y-04): cap the display name; v2.7.7 (Z-11): accept a
    // legacy empty name so old .vctkey files keep opening (_safeKeyName
    // falls back to 'key').
    if (nameLen > _maxName) {
      throw const KeyFileException(errBadKeyFile);
    }
    final bodyStart = _magicLen + 4 + nameLen;
    if (bodyStart + _saltLen + _nonceLen + _dkLen + _tagLen != data.length) {
      throw const KeyFileException(errBadKeyFile);
    }
    String name;
    try {
      name = utf8.decode(data.sublist(_magicLen + 4, bodyStart));
    } catch (_) {
      throw const KeyFileException(errBadKeyFile);
    }

    var pos = bodyStart;
    final salt = Uint8List.sublistView(data, pos, pos + _saltLen);
    pos += _saltLen;
    final nonce = Uint8List.sublistView(data, pos, pos + _nonceLen);
    pos += _nonceLen;
    final ct = Uint8List.sublistView(data, pos, pos + _dkLen);
    pos += _dkLen;
    final tag = Uint8List.sublistView(data, pos, pos + _tagLen);

    // kpar 0x04 containers authenticate their header (name included);
    // 0x03 containers from older releases have no AAD.
    final aad = kpar == kparMlKem768Authed ? data.sublist(0, bodyStart) : null;

    final wrap = await _pbkdf2('${password}::VCTKEY', salt, 32);
    Uint8List dk;
    try {
      dk = await _gcmDecrypt(wrap, nonce, ct, tag, aad: aad);
    } on SecretBoxAuthenticationError {
      throw const KeyFileException(errWrongKeyPassword);
    }
    return VctPrivateKey(name: _safeKeyName(name), dk: dk);
  }
}

// ---- Keychain container helpers (v3.0.0) ----

class _KeychainHeader {
  final String name;
  final String id;
  final int bodyStart;
  const _KeychainHeader(this.name, this.id, this.bodyStart);
}

_KeychainHeader _parseKeychainHeader(Uint8List data) {
  final magic = utf8.encode(keyMagic);
  if (data.length < _magicLen + 4) {
    throw const KeyFileException(errBadKeyFile);
  }
  for (var i = 0; i < _magicLen; i++) {
    if (data[i] != magic[i]) throw const KeyFileException(errBadKeyFile);
  }
  if (data[_magicLen] != keyTypePrivate ||
      data[_magicLen + 1] != kparKeychain) {
    throw const KeyFileException(errUnsupportedKeyParams);
  }
  final nameLen = data[_magicLen + 2] | (data[_magicLen + 3] << 8);
  if (nameLen > _maxName) throw const KeyFileException(errBadKeyFile);
  var pos = _magicLen + 4 + nameLen;
  if (pos + 2 > data.length) throw const KeyFileException(errBadKeyFile);
  final idLen = data[pos] | (data[pos + 1] << 8);
  if (idLen == 0 || idLen > _maxKeychainId) {
    throw const KeyFileException(errBadKeyFile);
  }
  pos += 2;
  if (pos + idLen > data.length) throw const KeyFileException(errBadKeyFile);
  final idEnd = pos + idLen;
  if (idEnd + _nonceLen + _dkLen + _tagLen != data.length) {
    throw const KeyFileException(errBadKeyFile);
  }
  String name;
  String id;
  try {
    name = utf8.decode(data.sublist(_magicLen + 4, _magicLen + 4 + nameLen));
    id = utf8.decode(data.sublist(pos, idEnd));
  } catch (_) {
    throw const KeyFileException(errBadKeyFile);
  }
  return _KeychainHeader(_safeKeyName(name), id, idEnd);
}

/// True when [data] is a keychain-wrapped private key (kpar 0x05).
bool isKeychainKey(Uint8List data) {
  try {
    final magic = utf8.encode(keyMagic);
    if (data.length < _magicLen + 2) return false;
    for (var i = 0; i < _magicLen; i++) {
      if (data[i] != magic[i]) return false;
    }
    return data[_magicLen] == keyTypePrivate &&
        data[_magicLen + 1] == kparKeychain;
  } catch (_) {
    return false;
  }
}

/// Device-key storage id of a keychain container, or null if it is not one.
String? keychainKeyId(Uint8List data) {
  if (!isKeychainKey(data)) return null;
  try {
    return _parseKeychainHeader(data).id;
  } catch (_) {
    return null;
  }
}

/// Display name of a keychain container (authenticated when unwrapped).
String? keychainKeyName(Uint8List data) {
  if (!isKeychainKey(data)) return null;
  try {
    return _parseKeychainHeader(data).name;
  } catch (_) {
    return null;
  }
}

/// Random storage id for a new keychain container.
String generateKeychainId() {
  final rng = Random.secure();
  return List.generate(
    16,
    (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

// ---- Generation & file IO ----

/// Generate a fresh ML-KEM-768 key pair named [name].
(VctPublicKey, VctPrivateKey) generateKeyPair(String name) {
  final (ek, dk) = _kem.generateKeyPair();
  return (
    VctPublicKey(name: name, ek: ek),
    VctPrivateKey(name: name, dk: dk),
  );
}

/// Sniff a key container: returns keyTypePublic / keyTypePrivate, or
/// throws KeyFileException(errBadKeyFile).
int sniffKeyType(Uint8List data) {
  final magic = utf8.encode(keyMagic);
  if (data.length < _magicLen + 4) {
    throw const KeyFileException(errBadKeyFile);
  }
  for (var i = 0; i < _magicLen; i++) {
    if (data[i] != magic[i]) throw const KeyFileException(errBadKeyFile);
  }
  final type = data[_magicLen];
  if (type != keyTypePublic && type != keyTypePrivate) {
    throw const KeyFileException(errBadKeyFile);
  }
  return type;
}

/// v3.0.2 (补充-4): true for old kpar 0x03 private-key containers whose
/// embedded display name is not authenticated (no AAD). The key material is
/// still genuine; only the name could have been altered.
bool isLegacyKeyNameUnauthenticated(Uint8List data) {
  try {
    if (data.length < _magicLen + 4) return false;
    final magic = utf8.encode(keyMagic);
    for (var i = 0; i < _magicLen; i++) {
      if (data[i] != magic[i]) return false;
    }
    return data[_magicLen] == keyTypePrivate &&
        data[_magicLen + 1] == kparMlKem768;
  } catch (_) {
    return false;
  }
}

/// Where key files live (the same user-visible location encrypted
/// outputs go: Documents on native, the browser key store on web).
Future<String> keysDirectory() => vfs.keysDirectory();

/// Unique path for a new key file: name.vctpub, name (1).vctpub, ...
///
/// v2.7.10 (audit AD-05): this used to sanitise only `[\\/:*?"<>|]` and
/// truncate by UTF-16 code units, so bidi/zero-width characters reached the
/// file name and an emoji could be cut into a lone surrogate. Reuse
/// [_safeKeyName], which strips those characters and truncates on a UTF-8
/// byte boundary.
Future<String> uniqueKeyPath(String dir, String name, String ext) async {
  var safe = _safeKeyName(name).replaceAll(RegExp(r'[:*?"<>|]'), '_');
  if (safe.isEmpty) safe = 'key';
  var candidate = p.join(dir, '$safe$ext');
  var i = 1;
  while (vfs.existsAt(candidate)) {
    candidate = p.join(dir, '$safe ($i)$ext');
    i++;
  }
  return candidate;
}

/// Atomic write on native builds; in-memory (plus localStorage
/// persistence) in the browser.
void writeKeyFile(String path, List<int> bytes) => vfs.writeBytes(path, bytes);

// ---- internals ----

int _checkContainerHeader(Uint8List data, int expectedType) {
  final magic = utf8.encode(keyMagic);
  if (data.length < _magicLen + 4) {
    throw const KeyFileException(errBadKeyFile);
  }
  for (var i = 0; i < _magicLen; i++) {
    if (data[i] != magic[i]) throw const KeyFileException(errBadKeyFile);
  }
  if (data[_magicLen] != expectedType) {
    throw const KeyFileException(errBadKeyFile);
  }
  final kpar = data[_magicLen + 1];
  if (kpar != kparMlKem768 && kpar != kparMlKem768Authed) {
    throw const KeyFileException(errUnsupportedKeyParams);
  }
  return kpar;
}

Uint8List _secureBytes(int len) {
  final b = Uint8List(len);
  for (var i = 0; i < len; i++) {
    b[i] = _rng.nextInt(256);
  }
  return b;
}

Future<List<int>> _pbkdf2(String password, List<int> salt, int outLen) async {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _wrapIters,
    bits: outLen * 8,
  );
  final derived = await pbkdf2.deriveKey(
    secretKey: SecretKey(utf8.encode(password)),
    nonce: salt,
  );
  return derived.extractBytes();
}

Future<({Uint8List cipherText, Uint8List mac})> _gcmEncrypt(
    List<int> key, List<int> nonce, List<int> plain,
    {List<int>? aad}) async {
  final box = await AesGcm.with256bits().encrypt(
    plain,
    secretKey: SecretKey(key),
    nonce: nonce,
    aad: aad ?? const <int>[],
  );
  return (
    cipherText: Uint8List.fromList(box.cipherText),
    mac: Uint8List.fromList(box.mac.bytes),
  );
}

Future<Uint8List> _gcmDecrypt(
    List<int> key, List<int> nonce, List<int> ct, List<int> tag,
    {List<int>? aad}) async {
  final clear = await AesGcm.with256bits().decrypt(
    SecretBox(ct, nonce: nonce, mac: Mac(tag)),
    secretKey: SecretKey(key),
    aad: aad ?? const <int>[],
  );
  return Uint8List.fromList(clear);
}
