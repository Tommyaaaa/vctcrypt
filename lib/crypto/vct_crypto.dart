/// VCTCrypt - Core Encryption Engine (Dart)
/// Author: Tommy
/// Algorithm: VCT-Crypt v1.1 (Triple AES-256-GCM + PBKDF2)
///
/// V1 file format (.VCT) - byte-compatible with CLI versions:
///   [MAGIC 12B] [SALT 48B] [N1 12B] [N2 12B] [N3 12B] [HMAC 32B] [L3_CT NB] [T3 16B]
///   L3 = AES-GCM(K3, N3, L2b)
///   L2b = [T2 16B] [L2_CT]  where L2 = AES-GCM(K2, N2, L1b)
///   L1b = [T1 16B] [L1_CT]  where L1 = AES-GCM(K1, N1, PAYLOAD)
///   PAYLOAD = [name_len 2B LE] [orig_name NB] [file_data NB]
///
/// V2 file format (.VCT) - adds decoy partition + duress wipe (GUI 1.1.0+):
///   [MAGIC 12B "VCTCRYPT2\0\0\0"]
///   [REAL_CT_LEN 8B LE]
///   [REAL:   SALT 48B] [N1 12B] [N2 12B] [N3 12B] [HMAC 32B]
///   [DECOY:  DSALT 48B] [DN1 12B] [DN2 12B] [DN3 12B] [DHMAC 32B]
///   [DURESS: XSALT 48B] [XHMAC 32B]
///   [REAL_L3_CT NB] [T3 16B]
///   [DECOY_L3_CT NB] [DT3 16B]
///
/// Deniability: ALL three sections are ALWAYS present, even when a feature
/// is unused (unused slots hold random bytes, indistinguishable from real
/// HMACs/ciphertext). Every V2 file has the same shape, so an attacker
/// cannot tell whether a decoy partition or duress password exists.
///
/// Decryption with password P (uniform 3-way verification, constant work):
///   1. HMAC(PBKDF2(P::V, salt),   salt+n1+n2+n3)   == REAL HMAC  -> decrypt real payload
///   2. HMAC(PBKDF2(P::V, dsalt),  dsalt+dn1+dn2+dn3) == DECOY HMAC -> decrypt decoy payload
///   3. HMAC(PBKDF2(P::V, xsalt),  xsalt)           == DURESS HMAC -> PERMANENTLY SHRED file
///   4. Otherwise -> wrong password

/// V4 file format (.VCT, GUI 2.5.0+) - authenticated header + HKDF split:
///   [MAGIC 12B "VCTCRYPT4\0\0\0"]
///   [VER 1B] [FLAGS 1B] [REAL_CT_LEN 8B LE]
///   [REAL:   SALT 48B] [N1 12B] [N2 12B] [N3 12B] [HMAC 32B]
///   [DECOY:  DSALT 48B] [DN1 12B] [DN2 12B] [DN3 12B] [DHMAC 32B]
///   [DURESS: XSALT 48B] [XHMAC 32B]
///   [REAL_L3_CT NB] [T3 16B]
///   [DECOY_L3_CT NB] [DT3 16B]
///
/// Two changes over V2 (same deniability properties, same 3-way uniform
/// verification):
///   1. Every GCM layer authenticates an AAD built from the header
///      (magic || ver || flags || realCtLen || salt || n1 || n2 || n3),
///      so flipping a length/flag/salt byte is detected by GCM instead of
///      silently re-routing decryption into the wrong branch.
///   2. One PBKDF2 per partition instead of four: the master key is split
///      into k1/k2/k3/vk with HMAC (HKDF-Expand style). The attacker's
///      cost is unchanged (still one full-strength PBKDF2 per guess and
///      per partition); the honest path just stops deriving the same
///      password four times under the same salt.
///
import 'dart:convert';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import '../platform/vfs.dart' as vfs;
import 'v5.dart' as v5;
import 'vct_keys.dart';
import 'vct_names.dart';
import 'vendor/mlkem/mlkem.dart';

export 'vct_names.dart' show sanitizeFileName;
export 'v5.dart' show V5Params;

// ---- Constants ----
const _magicV1 =
    'VCTCRYPT1\x00\x00\x00'; // 12 bytes (matches C: "VCTCRYPT1\0\0" + implicit C null)
const _magicV1Old =
    'VCTCRYPT1\x00\x00'; // 11 bytes - buggy old Flutter format (missing trailing \0)
const _magicV2 = 'VCTCRYPT2\x00\x00\x00'; // 12 bytes
const _magicV3 =
    'VCTCRYPT3\x00\x00\x00'; // 12 bytes - hybrid ML-KEM mode (v1.6.0)
const _magicV4 =
    'VCTCRYPT4\x00\x00\x00'; // 12 bytes - AAD + HKDF split (v2.5.0)
const _magicLen = 12;
const _saltSize = 48;
const _nonceSize = 12;
const _tagSize = 16;
const _hmacSize = 32;
const _pbkdf2Iters = 600000;
// v2.1.0 (P0 fix): the verification key now uses the SAME full iteration
// count as the encryption keys. Before, it used 10k, letting an offline
// attacker test a candidate password 60x cheaper by only checking the
// header HMAC. Files written before 2.1.0 used a 10k verification key,
// so every verify/decrypt path falls back to the legacy count below.
const _pbkdf2VIters = 600000;
const _pbkdf2VItersLegacy = 10000;

/// v2.6.0 (V-08): minimum password length in Unicode CODE POINTS.
/// `String.length` is UTF-16 code units, so "🔐🔐" used to count as 4 and
/// pass a 4-character check while carrying only 2 symbols. Counting runes
/// and requiring 8 removes that loophole (and makes 4-char brute force,
/// ~40 s on one GPU, no longer an accepted configuration).
const _minPasswordChars = 8;

int _passwordChars(String password) => password.runes.length;

bool _passwordTooShort(String password) =>
    _passwordChars(password) < _minPasswordChars;
const _maxFname = 512;

/// v2.5.0 (M2): hard ceiling on the plaintext we will load into memory.
///
/// The engine is whole-file (three nested GCM layers each copy the whole
/// buffer), so peak RSS is roughly 5-7x the file size. Mobile devices can
/// be limited to ~256 MB for the whole app, so 64 MB is the largest value
/// that stays safe everywhere. Refusing early is better than an
/// unpredictable OOM kill mid-encryption.
const _maxFileBytes = 64 * 1024 * 1024;
// v2.5.0 (M2): decrypting also loads the whole container. A V4 file is at
// most ~2x the plaintext (real + equally sized decoy slot) plus overhead,
// so the accept ceiling is wider than the encryption one.
const _maxVctBytes = 160 * 1024 * 1024;

// ---- V2 layout offsets ----
// [magic 12][realCtLen 8][salt 48][n1 12][n2 12][n3 12][hmac 32]
// [dsalt 48][dn1 12][dn2 12][dn3 12][dhmac 32][xsalt 48][xhmac 32]
const _v2RealCtLenOff = _magicLen; // 12
const _v2RealSaltOff = _v2RealCtLenOff + 8; // 20
const _v2RealHmacOff = _v2RealSaltOff + _saltSize + _nonceSize * 3; // 104
const _v2DecoySaltOff = _v2RealHmacOff + _hmacSize; // 136
const _v2DecoyHmacOff = _v2DecoySaltOff + _saltSize + _nonceSize * 3; // 220
const _v2DuressSaltOff = _v2DecoyHmacOff + _hmacSize; // 252
const _v2DuressHmacOff = _v2DuressSaltOff + _saltSize; // 300
const _v2HeaderLen = _v2DuressHmacOff + _hmacSize; // 332

// ---- V3 layout (hybrid ML-KEM, v1.6.0) ----
// Envelope: a random 32-byte CEK triple-encrypts the payload; the CEK
// is wrapped by one or two independent channels:
//   password channel : AES-GCM(PBKDF2("pw::V3", pwSalt), pwCt)
//   KEM channel      : (kemCt, ss) = ML-KEM-768.Encaps(ek_recipient)
//                      AES-GCM(HMAC(ss, "VCT3::KEM"||kemCt), kwCt)
//
// [magic 12][ver 1][flags 1][bodyCtLen 8]
// [KEM slot:  kemCt 1088][kwNonce 12][kwCt 32][kwTag 16]   (1148, filler when off)
// [PW slot:   pwSalt 48][pwNonce 12][pwCt 32][pwTag 16]    (108, filler when off)
// [body hdr:  salt2 48][n1 12][n2 12][n3 12][hmac 32]      (116)
// [bodyCt NB][bodyTag 16]
//
// flags bit0 = password channel active, bit1 = KEM channel active.
// Both slots are ALWAYS present (random filler when unused) so the
// file shape is uniform regardless of which channels are enabled.
// Body keys: k_i = HMAC(cek, "VCT3::i" || salt2), vk = HMAC(cek, "VCT3::V" || salt2)
// stored hmac = HMAC(vk, salt2 || n1 || n2 || n3)
const _v3VerOff = _magicLen; // 12
const _v3FlagsOff = _v3VerOff + 1; // 13
const _v3CtLenOff = _v3FlagsOff + 1; // 14
const _v3KemCtOff = _v3CtLenOff + 8; // 22
const _v3KemCtLen = 1088;
const _v3KwNonceOff = _v3KemCtOff + _v3KemCtLen; // 1110
const _v3KwCtOff = _v3KwNonceOff + _nonceSize; // 1122
const _v3KwTagOff = _v3KwCtOff + 32; // 1154
const _v3PwSaltOff = _v3KwTagOff + _tagSize; // 1170
const _v3PwNonceOff = _v3PwSaltOff + _saltSize; // 1218
const _v3PwCtOff = _v3PwNonceOff + _nonceSize; // 1230
const _v3PwTagOff = _v3PwCtOff + 32; // 1262
const _v3Salt2Off = _v3PwTagOff + _tagSize; // 1278
const _v3N1Off = _v3Salt2Off + _saltSize; // 1326
const _v3HmacOff = _v3N1Off + _nonceSize * 3; // 1362
const _v3HeaderLen = _v3HmacOff + _hmacSize; // 1394
const _v3LayoutVer = 0x01;
const _v3FlagPassword = 0x01;
const _v3FlagKem = 0x02;
const _kemCtLen = _v3KemCtLen;

// ---- V4 layout offsets (v2.5.0) ----
// [magic 12][ver 1][flags 1][realCtLen 8][real 116][decoy 116][duress 80]
const _v4VerOff = _magicLen; // 12
const _v4FlagsOff = _v4VerOff + 1; // 13
const _v4RealCtLenOff = _v4FlagsOff + 1; // 14
const _v4RealSaltOff = _v4RealCtLenOff + 8; // 22
const _v4RealHmacOff = _v4RealSaltOff + _saltSize + _nonceSize * 3; // 106
const _v4DecoySaltOff = _v4RealHmacOff + _hmacSize; // 138
const _v4DecoyHmacOff = _v4DecoySaltOff + _saltSize + _nonceSize * 3; // 222
const _v4DuressSaltOff = _v4DecoyHmacOff + _hmacSize; // 254
const _v4DuressHmacOff = _v4DuressSaltOff + _saltSize; // 302
const _v4HeaderLen = _v4DuressHmacOff + _hmacSize; // 334
// v2.6.0 (V-01/V-02/V-10): layout 0x02 binds the partition's slot id, the
// on-disk version/flags bytes and the duress slot into the GCM AAD. Files
// written by v2.5.0 (layout 0x01) stay readable through the legacy path.
const _v4LayoutVer = 0x02;
const _v4LayoutVerLegacy = 0x01;
const _v4SlotReal = 0x01;
const _v4SlotDecoy = 0x02;

/// Reserved flags byte. It carries no configuration but IS authenticated,
/// so a profile can grow later without a format change.
///
/// v2.7.10 (audit AD-01): bit0 now means "the decoy slot is committed".
/// New files set it; the real partition's AAD then also covers the decoy
/// partition's exact length and bytes, so trimming/appending the tail or
/// flipping any decoy byte breaks the real partition too. Files written
/// before 2.7.10 have this bit clear and keep their original AAD.
const _v4FlagTailBound = 0x01;
const _v4Flags = _v4FlagTailBound;

// ---- Format codes ----
const fmtNone = 0;
const fmtV1 = 1; // 12-byte V1 magic (CLI-compatible)
const fmtV1Old = 2; // 11-byte buggy V1 magic (old Flutter builds)
const fmtV2 = 3; // V2 with decoy/duress slots
const fmtV3 = 4; // V3 hybrid envelope (password and/or ML-KEM-768)
const fmtV4 = 5; // V4: authenticated header + HKDF key split (v2.5.0)
const fmtV5 = 6; // V5: streaming chunks + Argon2id + multi-recipient (v3.0.0)

// ---- Crypto primitives ----

Future<List<int>> _secureRandom(int length) async {
  final random = Random.secure();
  return List<int>.generate(length, (_) => random.nextInt(256));
}

Future<List<int>> _hmacSha256(
  List<int> key,
  List<int> data,
) async {
  final hmac = Hmac.sha256();
  final mac = await hmac.calculateMac(data, secretKey: SecretKey(key));
  return mac.bytes;
}

Future<List<int>> _pbkdf2(
  String password,
  List<int> salt,
  int iterations,
  int outLen,
) async {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: outLen * 8,
  );
  final derived = await pbkdf2.deriveKey(
    secretKey: SecretKey(utf8.encode(password)),
    nonce: salt,
  );
  return derived.extractBytes();
}

// ---- Key derivation ----

class _Keys {
  final List<int> k1, k2, k3, vk;
  _Keys(this.k1, this.k2, this.k3, this.vk);
}

Future<_Keys> _deriveKeys(
  String password,
  List<int> salt,
) async {
  final vk = await _pbkdf2('$password::V', salt, _pbkdf2VIters, 32);
  final k1 = await _pbkdf2('$password::1', salt, _pbkdf2Iters, 32);
  final k2 = await _pbkdf2('$password::2', salt, _pbkdf2Iters, 32);
  final k3 = await _pbkdf2('$password::3', salt, _pbkdf2Iters, 32);
  return _Keys(k1, k2, k3, vk);
}

/// Derive only the three body keys (no verification key). Used by the
/// V1/V2 decrypt path: the password was already verified by
/// _verifyPartitionHmac, so re-deriving the vk would be wasted work.
/// (v2.1.0 - keeps decrypt cost at 3x full-strength iterations.)
Future<_Keys> _deriveBodyKeys(
  String password,
  List<int> salt,
) async {
  final k1 = await _pbkdf2('$password::1', salt, _pbkdf2Iters, 32);
  final k2 = await _pbkdf2('$password::2', salt, _pbkdf2Iters, 32);
  final k3 = await _pbkdf2('$password::3', salt, _pbkdf2Iters, 32);
  return _Keys(k1, k2, k3, const []);
}

/// v2.5.0 (M3): one full-strength PBKDF2 per partition, then HMAC-Expand
/// (HKDF-Expand style) for k1/k2/k3/vk.
///
/// Security is unchanged: an offline attacker still pays one 600k-iteration
/// PBKDF2 per guessed password per partition, because each partition has a
/// different salt. The four-fold redundancy the V1/V2 derivation had (same
/// salt, same password, four times) only slowed the honest path down.
Future<_Keys> _deriveKeysV4(String password, List<int> salt) async {
  final master = await _pbkdf2('$password::M4', salt, _pbkdf2Iters, 32);
  Future<List<int>> sub(String label) => _hmacSha256(
        master,
        <int>[...utf8.encode('VCT4::$label'), ...salt],
      );
  return _Keys(await sub('1'), await sub('2'), await sub('3'), await sub('V'));
}

// ---- AES-GCM wrappers ----

Future<({List<int> cipherText, List<int> tag})> _aesGcmEncrypt(
  List<int> key,
  List<int> nonce,
  List<int> plainText, {
  List<int>? aad,
}) async {
  final aesGcm = AesGcm.with256bits();
  final secretBox = await aesGcm.encrypt(
    plainText,
    secretKey: SecretKey(key),
    nonce: nonce,
    aad: aad ?? const <int>[],
  );
  return (cipherText: secretBox.cipherText, tag: secretBox.mac.bytes);
}

Future<List<int>> _aesGcmDecrypt(
  List<int> key,
  List<int> nonce,
  List<int> cipherText,
  List<int> tag, {
  List<int>? aad,
}) async {
  final aesGcm = AesGcm.with256bits();
  final secretBox = SecretBox(
    cipherText,
    nonce: nonce,
    mac: Mac(tag),
  );
  return aesGcm.decrypt(secretBox,
      secretKey: SecretKey(key), aad: aad ?? const <int>[]);
}

/// v2.5.0 (H5): AAD binding a V4 partition's ciphertext to its header.
///
/// Everything a parser reads before decrypting goes in here: magic, layout
/// version, flags, the real ciphertext length, this partition's salt and
/// its three nonces. Any flip in those bytes makes every GCM layer fail
/// with an authentication error instead of silently steering decryption
/// into a different branch (e.g. a forged realCtLen pointing the "decoy"
/// slice at real ciphertext).
///
/// v2.6.0 (V-01/V-02/V-10): layout 0x02 additionally binds:
///   * [slot] - so a real ciphertext copied into the decoy slot (or vice
///     versa) no longer authenticates, killing the silent slot swap;
///   * the on-disk version/flags bytes - previously rebuilt from constants,
///     so flipping flags "authenticated" the original value instead;
///   * the duress salt + HMAC - so a duress slot grafted from another file
///     invalidates the real/decoy partitions it is attached to.
/// Callers handling a legacy 0x01 file simply omit the new arguments.
List<int> _buildV4Aad({
  required List<int> salt,
  required List<int> n1,
  required List<int> n2,
  required List<int> n3,
  required int ctLen,
  int layoutVer = _v4LayoutVerLegacy,
  // Legacy layout 0x01 files always wrote a 0x00 flags byte into the AAD,
  // so the default must stay 0 here; new files pass [_v4Flags] explicitly.
  int flags = 0,
  int slot = 0,
  List<int>? duressSalt,
  List<int>? duressHmac,
  int decoyCtLen = 0,
  List<int>? tailCommit,
}) {
  final b = BytesBuilder();
  b.add(utf8.encode(_magicV4));
  b.addByte(layoutVer);
  b.addByte(flags);
  var v = ctLen;
  for (var i = 0; i < 8; i++) {
    b.addByte(v & 0xFF);
    v = v ~/ 256;
  }
  b.add(salt);
  b.add(n1);
  b.add(n2);
  b.add(n3);
  if (layoutVer >= _v4LayoutVer) {
    b.addByte(slot);
    b.add(duressSalt ?? const <int>[]);
    b.add(duressHmac ?? const <int>[]);
  }
  // v2.7.10 (AD-01): authenticated tail binding. [decoyCtLen] is the exact
  // decoy ciphertext length; [tailCommit] is a SHA-256 over the whole decoy
  // slot (header + ciphertext + tag) and is supplied for the REAL partition
  // only - the decoy cannot commit to its own tag. Either one changing makes
  // the real GCM tag fail, so a keyless edit of the tail can no longer leave
  // the real payload readable while breaking the decoy.
  if (layoutVer >= _v4LayoutVer && (flags & _v4FlagTailBound) != 0) {
    var d = decoyCtLen;
    for (var i = 0; i < 8; i++) {
      b.addByte(d & 0xFF);
      d = d ~/ 256;
    }
    if (tailCommit != null) b.add(tailCommit);
  }
  return b.takeBytes();
}

// ---- File helpers ----

Uint8List _readFile(String path) => vfs.readBytes(path);

/// Atomic file write on native; in-memory store on the web.
void _writeFile(String path, List<int> data) => vfs.writeBytes(path, data);

/// Best-effort secure delete: one pass of random data, then unlink.
///
/// Honest limits: on SSDs, snapshots and copy-on-write filesystems the
/// overwrite may never reach the original physical blocks. This is
/// "looks like corruption" defence, not a guarantee - encryption is the
/// real protection.
///
/// [quick] (v2.6.0, V-13): truncate the file and overwrite only a small
/// fixed-size prefix instead of streaming random data over the whole
/// length. Used by the duress path, where the size-proportional write
/// time and disk activity made a duress trigger observable (a wrong
/// password never costs I/O that scales with the file). The data is
/// destroyed by truncation either way; only the overwrite pass is bounded.
Future<void> _shredFile(String path, {bool quick = false}) =>
    vfs.shredAt(path, quick: quick);

// ---- Format detection ----

/// Detects file format:
/// fmtNone (0) / fmtV1 (1) / fmtV1Old (2) / fmtV2 (3) / fmtV3 (4) / fmtV4 (5)
int detectFormat(Uint8List data) {
  if (data.length < 11) return fmtNone;

  if (data.length >= 12) {
    if (v5.isV5Magic(Uint8List.fromList(data.sublist(0, 12)))) return fmtV5;

    final v4 = utf8.encode(_magicV4);
    bool v4Match = true;
    for (int i = 0; i < 12; i++) {
      if (data[i] != v4[i]) {
        v4Match = false;
        break;
      }
    }
    if (v4Match) return fmtV4;

    final v3 = utf8.encode(_magicV3);
    bool v3Match = true;
    for (int i = 0; i < 12; i++) {
      if (data[i] != v3[i]) {
        v3Match = false;
        break;
      }
    }
    if (v3Match) return fmtV3;

    final v2 = utf8.encode(_magicV2);
    bool v2Match = true;
    for (int i = 0; i < 12; i++) {
      if (data[i] != v2[i]) {
        v2Match = false;
        break;
      }
    }
    if (v2Match) return fmtV2;

    final v1 = utf8.encode(_magicV1);
    bool v1Match = true;
    for (int i = 0; i < 12; i++) {
      if (data[i] != v1[i]) {
        v1Match = false;
        break;
      }
    }
    if (v1Match) return fmtV1;
  }

  // 11-byte buggy V1 magic (old Flutter format - data shifted 1 byte left)
  final v1Old = utf8.encode(_magicV1Old);
  bool oldMatch = true;
  for (int i = 0; i < 11; i++) {
    if (data[i] != v1Old[i]) {
      oldMatch = false;
      break;
    }
  }
  if (oldMatch) return fmtV1Old;

  return fmtNone;
}

bool isVctFile(String path) {
  try {
    // v3.0.0: only read the magic prefix - never the whole file.
    return detectFormat(vfs.readPrefix(path, 12)) != fmtNone;
  } catch (_) {
    return false;
  }
}

/// Metadata extracted from a VCT file header WITHOUT any password
/// (v1.2.0 "Inspect" feature).
///
/// Deniability guarantee: only format-level facts are exposed. A V2
/// file ALWAYS contains all three slots (real/decoy/duress) whether or
/// not those features were used, so the inspector can never tell
/// whether a decoy or duress password exists.
class VctFileInfo {
  /// One of [fmtV1], [fmtV1Old], [fmtV2], [fmtV3], [fmtV4] or [fmtNone].
  final int format;

  /// Total file size in bytes.
  final int fileSize;

  /// File modification time.
  final DateTime modified;

  /// Size of the encrypted real payload (V2/V3/V4; null for V1).
  final int? realCtLen;

  /// Header size in bytes (V4: 334, V3: 1394, V2: 332, V1: 128,
  /// V1-old: 127 because its magic is one byte shorter).
  final int headerLen;

  /// v2.5.0 (H4): no channel information is exposed any more.
  ///
  /// V3 used to store "password channel active / KEM channel active" in a
  /// plaintext flags byte, and the inspector reported it - which handed an
  /// observer the one fact the deniability design exists to hide. The
  /// field is retained only so callers keep compiling; it is always null,
  /// meaning "unknown until a key or password is actually tried".
  bool? get hasKemChannel => null;

  /// See [hasKemChannel] - always null (unknown without a password/key).
  bool? get hasPasswordChannel => null;

  const VctFileInfo({
    required this.format,
    required this.fileSize,
    required this.modified,
    this.realCtLen,
    required this.headerLen,
  });

  bool get isValid => format != fmtNone;
  bool get isV2 => format == fmtV2;
  bool get isV3 => format == fmtV3;
  bool get isV4 => format == fmtV4;
  bool get isV5 => format == fmtV5;
}

/// Read only the header of [path] and return its public metadata.
/// Throws FileSystemException on IO errors.
VctFileInfo inspectVctFile(String path) {
  final size = vfs.lengthOf(path);
  final modified = vfs.modifiedOf(path);

  final probe = vfs.readPrefix(path, 52);
  final format = detectFormat(probe);
  if (format == fmtNone) {
    return VctFileInfo(
      format: fmtNone,
      fileSize: size,
      modified: modified,
      headerLen: 0,
    );
  }

  if (format == fmtV5) {
    final info = v5.parseV5Prefix(probe);
    final headerLen = info?.headerLen ?? 340;
    return VctFileInfo(
      format: format,
      fileSize: size,
      modified: modified,
      realCtLen: info?.realPlainLen,
      headerLen: headerLen,
    );
  }

  final n = size < _v3HeaderLen ? size : _v3HeaderLen;
  final head = n <= probe.length ? probe : vfs.readPrefix(path, n);

  if (format == fmtV3) {
    if (head.length < _v3HeaderLen) {
      return VctFileInfo(
        format: format,
        fileSize: size,
        modified: modified,
        headerLen: _v3HeaderLen,
      );
    }
    final ctLen = _readU64LE(head, _v3CtLenOff);
    return VctFileInfo(
      format: format,
      fileSize: size,
      modified: modified,
      realCtLen: ctLen > 0 ? ctLen : null,
      headerLen: _v3HeaderLen,
    );
  }

  if (format == fmtV4) {
    if (head.length < _v4HeaderLen) {
      return VctFileInfo(
        format: format,
        fileSize: size,
        modified: modified,
        headerLen: _v4HeaderLen,
      );
    }
    return VctFileInfo(
      format: format,
      fileSize: size,
      modified: modified,
      realCtLen: _readU64LE(head, _v4RealCtLenOff) > 0
          ? _readU64LE(head, _v4RealCtLenOff)
          : null,
      headerLen: _v4HeaderLen,
    );
  }

  if (format == fmtV2) {
    // Guard: a truncated V2 file (< header size) has no readable
    // payload length - report the format but skip the length field.
    if (head.length >= _v2HeaderLen) {
      final ctLen = _readU64LE(head, _v2RealCtLenOff);
      return VctFileInfo(
        format: format,
        fileSize: size,
        modified: modified,
        realCtLen: ctLen > 0 ? ctLen : null,
        headerLen: _v2HeaderLen,
      );
    }
    return VctFileInfo(
      format: format,
      fileSize: size,
      modified: modified,
      headerLen: _v2HeaderLen,
    );
  }

  // V1: 12 + 48 + 36 + 32 = 128. V1-old has an 11-byte magic, so 127
  // (audit X-22).
  return VctFileInfo(
    format: format,
    fileSize: size,
    modified: modified,
    headerLen: format == fmtV1Old ? 127 : 128,
  );
}

/// Encrypted output file name for [input].
///
/// v2.6.0 (V-05): the output name no longer echoes the original one. A
/// name like "offshore-bank-credentials.docx" used to be preserved as
/// "offshore-bank-credentials.VCT" - anyone able to list the folder learned
/// the document's topic without a password. A random 128-bit suffix keeps
/// the container anonymous; the original name is restored from the
/// encrypted payload on decryption.
String _encFileName() {
  final r = Random.secure();
  final id = List.generate(
    16,
    (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return 'vct-$id.VCT';
}

/// Decide where an output file should be written.
///
/// Desktop: next to the input file (classic behaviour).
///
/// Mobile: the system pickers hand us a COPY inside the app sandbox tmp
/// (iOS Inbox / Android cache). Writing "next to the input" would bury
/// the result where no file manager can see it, so we write to:
///   iOS     -> Documents (visible in the Files app via UIFileSharingEnabled)
///   Android -> external app files dir (visible to file managers / USB)
///
/// Never silently overwrites an existing file: appends " (n)" before the
/// extension. Also refuses to overwrite the input itself.
Future<String> _chooseOutputPath(String fileName, String inputPath) async {
  // The name comes from the ciphertext and is fully attacker controlled.
  // Never join it into a path un-sanitized.
  final safeName = sanitizeFileName(fileName);
  return vfs.outputPathFor(safeName, inputPath);
}

// ---- Partition encrypt/decrypt ----

/// One encrypted partition: header material + body (ciphertext + tag).
class _Partition {
  final List<int> salt;
  final List<int> n1, n2, n3;
  final List<int> hmac;
  final List<int> ct;
  final List<int> tag;
  _Partition({
    required this.salt,
    required this.n1,
    required this.n2,
    required this.n3,
    required this.hmac,
    required this.ct,
    required this.tag,
  });
}

/// Build payload: [name_len 2B LE (UTF-8 byte length)] [name] [file_data]
/// NOTE: length is the UTF-8 BYTE count (matches C CLI semantics); v1.0
/// Flutter stored the character count, which garbled non-ASCII filenames.
List<int> _buildPayload(String filePath, List<int> fileData) {
  final base = p.basename(filePath);
  var nameBytes = utf8.encode(base);
  if (nameBytes.length > 0xFFFF) {
    nameBytes = nameBytes.sublist(0, 0xFFFF);
  }
  final payload = BytesBuilder();
  payload.addByte(nameBytes.length & 0xFF);
  payload.addByte((nameBytes.length >> 8) & 0xFF);
  payload.add(nameBytes);
  payload.add(fileData);
  return payload.toBytes();
}

/// Triple-encrypt one payload under [password] with fresh random material.
Future<_Partition> _encryptPartition(
  String password,
  List<int> payload,
  String progressCode,
  ProgressCallback? onProgress,
) async {
  onProgress?.call('DERIVING');

  final salt = await _secureRandom(_saltSize);
  final n1 = await _secureRandom(_nonceSize);
  final n2 = await _secureRandom(_nonceSize);
  final n3 = await _secureRandom(_nonceSize);

  final keys = await _deriveKeys(password, salt);

  onProgress?.call(progressCode);

  // Layer 1
  final l1 = await _aesGcmEncrypt(keys.k1, n1, payload);
  final l1b = BytesBuilder()
    ..add(l1.tag)
    ..add(l1.cipherText);

  // Layer 2
  final l2 = await _aesGcmEncrypt(keys.k2, n2, l1b.toBytes());
  final l2b = BytesBuilder()
    ..add(l2.tag)
    ..add(l2.cipherText);

  // Layer 3
  final l3 = await _aesGcmEncrypt(keys.k3, n3, l2b.toBytes());

  // Verification HMAC over header material
  final hData = BytesBuilder()
    ..add(salt)
    ..add(n1)
    ..add(n2)
    ..add(n3);
  final hmacVal = await _hmacSha256(keys.vk, hData.toBytes());

  return _Partition(
    salt: salt,
    n1: n1,
    n2: n2,
    n3: n3,
    hmac: hmacVal,
    ct: l3.cipherText,
    tag: l3.tag,
  );
}

/// A partition whose slots are pure random filler (used when a feature is
/// disabled, so every V2 file has identical shape -> plausible deniability).
///
/// [targetLen]: when set, the filler is sized to be *comparable* to the real
/// partition (+/- 20% jitter) instead of a fixed 240..2039 bytes. A fixed
/// range leaks whether a decoy exists: the real ciphertext length is stored
/// in the header in plaintext, so `fileSize - realCtLen - overhead` reveals
/// the filler size - and therefore "a decoy was set" - at a glance.
Future<_Partition> _randomPartition({int? targetLen}) async {
  final rng = Random.secure();
  int fillerCtLen;
  if (targetLen != null && targetLen > 0) {
    // +/-20% jitter around the real partition so the two are
    // indistinguishable by length. The floor keeps tiny files sensible.
    final jitter = (targetLen * 0.2).round().clamp(1, 4096);
    fillerCtLen = targetLen - jitter + rng.nextInt(2 * jitter + 1);
    if (fillerCtLen < 240) fillerCtLen = 240 + rng.nextInt(1800);
  } else {
    fillerCtLen = 240 + rng.nextInt(1800); // plausible body size
  }
  return _Partition(
    salt: await _secureRandom(_saltSize),
    n1: await _secureRandom(_nonceSize),
    n2: await _secureRandom(_nonceSize),
    n3: await _secureRandom(_nonceSize),
    hmac: await _secureRandom(_hmacSize),
    ct: await _secureRandom(fillerCtLen),
    tag: await _secureRandom(_tagSize),
  );
}

/// V4: triple-encrypt one payload with the header bound in as AAD.
///
/// [headerCtLen] is the value that will be written into the file header's
/// REAL_CT_LEN field. Both partitions authenticate the SAME header bytes
/// (the file has only one length field), so the decoy partition must be
/// encrypted with the real partition's length, not its own.
Future<_Partition> _encryptPartitionV4(
  String password,
  List<int> payload,
  String progressCode,
  ProgressCallback? onProgress, {
  required int headerCtLen,
  required int slot,
  required List<int> duressSalt,
  required List<int> duressHmac,
  int decoyCtLen = 0,
  List<int>? tailCommit,
}) async {
  onProgress?.call('DERIVING');

  final salt = await _secureRandom(_saltSize);
  final n1 = await _secureRandom(_nonceSize);
  final n2 = await _secureRandom(_nonceSize);
  final n3 = await _secureRandom(_nonceSize);

  // GCM keeps the plaintext length, so the ciphertext length that will be
  // written into the header is already known here - and it is part of the
  // AAD, which means a forged length breaks authentication.
  final aad = _buildV4Aad(
    salt: salt,
    n1: n1,
    n2: n2,
    n3: n3,
    ctLen: headerCtLen,
    layoutVer: _v4LayoutVer,
    flags: _v4Flags,
    slot: slot,
    duressSalt: duressSalt,
    duressHmac: duressHmac,
    decoyCtLen: decoyCtLen,
    tailCommit: tailCommit,
  );

  final keys = await _deriveKeysV4(password, salt);

  onProgress?.call(progressCode);

  final l1 = await _aesGcmEncrypt(keys.k1, n1, payload, aad: aad);
  final l1b = BytesBuilder()
    ..add(l1.tag)
    ..add(l1.cipherText);

  final l2 = await _aesGcmEncrypt(keys.k2, n2, l1b.toBytes(), aad: aad);
  final l2b = BytesBuilder()
    ..add(l2.tag)
    ..add(l2.cipherText);

  final l3 = await _aesGcmEncrypt(keys.k3, n3, l2b.toBytes(), aad: aad);

  final hData = BytesBuilder()
    ..add(salt)
    ..add(n1)
    ..add(n2)
    ..add(n3);
  final hmacVal = await _hmacSha256(keys.vk, hData.toBytes());

  return _Partition(
    salt: salt,
    n1: n1,
    n2: n2,
    n3: n3,
    hmac: hmacVal,
    ct: l3.cipherText,
    tag: l3.tag,
  );
}

/// v2.7.10 (AD-01): SHA-256 over the entire decoy slot.
///
/// Covers the decoy salt, nonces, verification HMAC and the full
/// `[ciphertext][tag]` body. Binding this digest into the real partition's
/// AAD means any change anywhere in the decoy slot - including a one-byte
/// trim or append - invalidates the real partition as well, closing the
/// keyless "real still opens, decoy reports CORRUPT" deniability break.
Future<List<int>> _decoyCommit(_Partition p) async {
  final b = BytesBuilder()
    ..add(p.salt)
    ..add(p.n1)
    ..add(p.n2)
    ..add(p.n3)
    ..add(p.hmac)
    ..add(p.ct)
    ..add(p.tag);
  final digest = await Sha256().hash(b.takeBytes());
  return digest.bytes;
}

/// V4 uniform verification: one PBKDF2, returns the ready-to-use key set
/// (or null when the password does not belong to this partition).
Future<_Keys?> _v4VerifyPartition(
  String password,
  List<int> salt,
  List<int> n1,
  List<int> n2,
  List<int> n3,
  List<int> storedHmac,
) async {
  final keys = await _deriveKeysV4(password, salt);
  final hData = BytesBuilder()
    ..add(salt)
    ..add(n1)
    ..add(n2)
    ..add(n3);
  final computed = await _hmacSha256(keys.vk, hData.toBytes());
  return _constantTimeEq(computed, storedHmac) ? keys : null;
}

/// Internal result carrying decrypted bytes (not yet written to disk)
class _InternalResult {
  final bool success;
  final String? error;
  final String? originalName;
  final List<int>? fileBytes;
  _InternalResult(
      {this.success = true, this.error, this.originalName, this.fileBytes});
}

/// Decrypt the 3-layer body of one partition with pre-derived keys.
/// [aad] is non-null for V4 partitions (authenticated header binding).
Future<_InternalResult> _decryptBody(
  _Keys keys,
  List<int> n1,
  List<int> n2,
  List<int> n3,
  List<int> l3Ct,
  List<int> t3, {
  List<int>? aad,
}) async {
  // v2.5.0 (H5): with AAD-bound headers a tampered byte makes GCM throw.
  // Convert that into the same "corrupted" result the rest of the code
  // returns instead of leaking an exception message to the caller.
  try {
    final l2b = await _aesGcmDecrypt(keys.k3, n3, l3Ct, t3, aad: aad);
    if (l2b.length < _tagSize) {
      return _InternalResult(success: false, error: 'CORRUPT');
    }
    final t2 = l2b.sublist(0, _tagSize);
    final l2Ct = l2b.sublist(_tagSize);

    final l1b = await _aesGcmDecrypt(keys.k2, n2, l2Ct, t2, aad: aad);
    if (l1b.length < _tagSize) {
      return _InternalResult(success: false, error: 'CORRUPT');
    }
    final t1 = l1b.sublist(0, _tagSize);
    final l1Ct = l1b.sublist(_tagSize);

    final payload = await _aesGcmDecrypt(keys.k1, n1, l1Ct, t1, aad: aad);
    if (payload.length < 2) {
      return _InternalResult(success: false, error: 'PAYLOAD_CORRUPT');
    }

    // Parse payload: [name_len 2B LE] [name] [file_data]
    final nameLen = payload[0] | (payload[1] << 8);
    // v2.7.5 (audit X-19 / v2.7.6 Y-04): the writer caps at 0xFFFF, so the
    // reader must accept the same range. A 512-byte cap here rejected files
    // written by older versions (which preserved the payload but truncated
    // only the *display* name).
    if (2 + nameLen > payload.length) {
      return _InternalResult(success: false, error: 'PAYLOAD_CORRUPT');
    }

    String origName;
    try {
      origName = utf8.decode(payload.sublist(2, 2 + nameLen));
    } catch (_) {
      return _InternalResult(success: false, error: 'PAYLOAD_CORRUPT');
    }
    final fileBytes = payload.sublist(2 + nameLen);

    return _InternalResult(
      success: true,
      originalName: origName,
      fileBytes: fileBytes,
    );
  } catch (_) {
    return _InternalResult(success: false, error: 'CORRUPT');
  }
}

/// Constant-time comparison of two equal-length byte lists.
bool _constantTimeEq(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (int i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// Verify a partition HMAC: HMAC(PBKDF2(password::V, salt), data)
/// v2.1.0: verifies with the full iteration count first (closes the cheap
/// 10k offline-brute-force shortcut), then falls back to the legacy 10k
/// count so files written before 2.1.0 still open.
Future<bool> _verifyPartitionHmac(
  String password,
  List<int> salt,
  List<int> n1,
  List<int> n2,
  List<int> n3,
  List<int> storedHmac,
) async {
  final hData = BytesBuilder()
    ..add(salt)
    ..add(n1)
    ..add(n2)
    ..add(n3);
  final hb = hData.toBytes();

  final vk = await _pbkdf2('$password::V', salt, _pbkdf2VIters, 32);
  final computed = await _hmacSha256(vk, hb);
  // v2.7.5 (audit X-11): always run the legacy fallback too. Previously a
  // hit returned after 600K iterations while a miss cost 610K, a 1.6%
  // signal on "this guess was right". Both paths now do identical work.
  final legacyVk = await _pbkdf2('$password::V', salt, _pbkdf2VItersLegacy, 32);
  final legacyComputed = await _hmacSha256(legacyVk, hb);
  final fullHit = _constantTimeEq(computed, storedHmac);
  final legacyHit = _constantTimeEq(legacyComputed, storedHmac);
  return fullHit || legacyHit;
}

/// Verify the duress HMAC: HMAC(PBKDF2(duressPassword::V, xsalt), xsalt)
/// v2.1.0: full iteration count first, legacy 10k fallback for old files.
Future<bool> _verifyDuressHmac(
  String password,
  List<int> xsalt,
  List<int> storedHmac,
) async {
  final vk = await _pbkdf2('$password::V', xsalt, _pbkdf2VIters, 32);
  final computed = await _hmacSha256(vk, xsalt);
  // v2.7.5 (audit X-11): same constant-work treatment as the partition
  // HMAC, so a duress hit is not faster than a miss.
  final legacyVk =
      await _pbkdf2('$password::V', xsalt, _pbkdf2VItersLegacy, 32);
  final legacyComputed = await _hmacSha256(legacyVk, xsalt);
  final fullHit = _constantTimeEq(computed, storedHmac);
  final legacyHit = _constantTimeEq(legacyComputed, storedHmac);
  return fullHit || legacyHit;
}

/// Write decrypted bytes to a user-visible location.
/// (Desktop: next to the .VCT file. Mobile: app Documents / external files.)
/// [outputPath], when given, bypasses the location chooser (used by the
/// Secure Notes feature to keep plaintext out of Documents).
Future<DecryptResult> _writeDecrypted(String vctPath, _InternalResult internal,
    {String? outputPath}) async {
  // v2.7.5 (audit X-02): sanitise here, not only in _chooseOutputPath. The
  // name is attacker-supplied and is also used by the UI for the download
  // attribute, the share sheet and the success label - all of which used
  // to render bidi tricks like "photo\u202Egpj.exe" as "photoexe.jpg".
  final origName = sanitizeFileName(internal.originalName ?? 'decrypted_file');
  try {
    final outPath = outputPath ?? await _chooseOutputPath(origName, vctPath);
    _writeFile(outPath, internal.fileBytes!);
    return DecryptResult(
      success: true,
      outputPath: outPath,
      originalName: origName,
      outputSize: internal.fileBytes!.length,
    );
  } catch (_) {
    // v3.0.2 (AF-01): a write failure on the legacy V1-V4 paths is an
    // environment/IO problem, not a damaged container.
    return DecryptResult(success: false, error: 'IO_ERROR');
  }
}

// ---- Public API ----

/// Options for V2/V4 encryption (GUI 1.1.0+).
class EncryptOptions {
  /// Decoy password: entering it during decryption reveals [decoyFilePath]
  /// instead of the real file (plausible deniability).
  final String? decoyPassword;

  /// File that will be revealed when the decoy password is entered.
  final String? decoyFilePath;

  /// Duress password: entering it during decryption PERMANENTLY DESTROYS
  /// the entire encrypted file (irreversible, includes the decoy partition).
  final String? duressPassword;

  /// Securely shred the original file after successful encryption
  /// (random overwrite + verified output before deleting).
  final bool shredOriginal;

  /// v3.0.0: recipient public keys (.vctpub). One file can be encrypted to
  /// any number of recipients (up to 32); the password becomes optional
  /// when at least one recipient is given.
  final List<VctPublicKey> recipients;

  /// v3.0.0: write the legacy V4 container instead of V5. Kept for
  /// compatibility tests and old workflows; the GUI always uses V5.
  final bool legacyV4;

  /// v3.0.0: V5 KDF/chunk tuning. Defaults are the production profile.
  final v5.V5Params v5Params;

  const EncryptOptions({
    this.decoyPassword,
    this.decoyFilePath,
    this.duressPassword,
    this.shredOriginal = false,
    this.recipients = const [],
    this.legacyV4 = false,
    this.v5Params = const v5.V5Params(),
  });
}

class EncryptResult {
  final bool success;
  final String? outputPath;
  final int? outputSize;
  final String? error;
  final bool usedDecoy;
  final bool usedDuress;
  final bool shreddedOriginal;

  /// v1.6.0: the output is a V3 hybrid file with an ML-KEM recipient.
  final bool usedKem;
  EncryptResult({
    this.success = true,
    this.outputPath,
    this.outputSize,
    this.error,
    this.usedDecoy = false,
    this.usedDuress = false,
    this.shreddedOriginal = false,
    this.usedKem = false,
  });
}

class DecryptResult {
  final bool success;
  final String? outputPath;
  final String? originalName;
  final int? outputSize;
  final String? error;

  /// True when the DECOY password was entered and the decoy file was
  /// decrypted. IMPORTANT: the UI must NOT behave differently for decoy
  /// decryption - identical success screen is what makes it deniable.
  /// v2.7.5 (audit X-15): never read by `lib/screens/`; test/audit only.
  final bool isDecoy;

  /// True when the duress password was entered: the file has been
  /// permanently shredded. The returned error is 'WRONG_PASSWORD' on
  /// purpose - observers must not be able to tell duress was triggered.
  /// v2.7.5 (audit X-15): test/audit only; the UI deliberately ignores it.
  final bool duressTriggered;

  DecryptResult({
    this.success = true,
    this.outputPath,
    this.originalName,
    this.outputSize,
    this.error,
    this.isDecoy = false,
    this.duressTriggered = false,
  });
}

typedef ProgressCallback = void Function(String message);

/// Read a little-endian u64 length field.
///
/// v2.7.10 (audit AD-06): a crafted header can put 0xFFFFFFFFFFFFFFFF here.
/// On the web `int` is a JS double (53-bit safe), so the old loop produced an
/// imprecise value and the caller's `sublist` threw a RangeError that was
/// shown to the user verbatim. Any value that cannot be a real container
/// length is rejected as -1, and every caller already treats `<= 0` as
/// CORRUPT.
int _readU64LE(Uint8List data, int offset) {
  var value = 0;
  for (int i = 7; i >= 0; i--) {
    value = value * 256 + data[offset + i];
    if (value > _maxVctBytes) return -1;
  }
  return value;
}

void _writeU64LE(BytesBuilder builder, int value) {
  var v = value;
  for (int i = 0; i < 8; i++) {
    builder.addByte(v & 0xFF);
    v = v ~/ 256;
  }
}

Future<EncryptResult> encryptFile(
  String filePath,
  String password,
  ProgressCallback? onProgress, {
  EncryptOptions? options,
  String? outputPath,
}) async {
  // v3.0.0: V5 is the default format. Legacy V4 stays available through
  // options.legacyV4 for old tests / explicit V4 output.
  final legacyV4 = options?.legacyV4 ?? false;
  if (!legacyV4) {
    try {
      final recipients = options?.recipients ?? const <VctPublicKey>[];
      if (password.isEmpty && recipients.isEmpty) {
        return EncryptResult(success: false, error: 'NO_UNLOCK_CHANNEL');
      }
      if (password.isNotEmpty && _passwordTooShort(password)) {
        return EncryptResult(success: false, error: 'PASSWORD_TOO_SHORT');
      }
      final r = await v5.v5EncryptFile(
        filePath,
        password: password,
        recipients: recipients,
        decoyPassword: options?.decoyPassword,
        decoyFilePath: options?.decoyFilePath,
        duressPassword: options?.duressPassword,
        params: options?.v5Params ?? const v5.V5Params(),
        outputPath: outputPath,
        onProgress: onProgress,
        shredOriginal: options?.shredOriginal ?? false,
      );
      return EncryptResult(
        success: true,
        outputPath: r.outputPath,
        outputSize: r.outputSize,
        usedDecoy: r.usedDecoy,
        usedDuress: r.usedDuress,
        usedKem: r.usedKem,
        shreddedOriginal: r.shreddedOriginal,
      );
    } on v5.V5Exception catch (e) {
      return EncryptResult(success: false, error: e.code);
    } on RangeError {
      return EncryptResult(success: false, error: 'CORRUPT');
    } on ArgumentError {
      return EncryptResult(success: false, error: 'BAD_KEY_FILE');
    } catch (_) {
      return EncryptResult(success: false, error: 'IO_ERROR');
    }
  }
  return _encryptFileV4(filePath, password, onProgress,
      options: options, outputPath: outputPath);
}

Future<EncryptResult> _encryptFileV4(
  String filePath,
  String password,
  ProgressCallback? onProgress, {
  EncryptOptions? options,
  String? outputPath,
}) async {
  try {
    if (_passwordTooShort(password)) {
      return EncryptResult(success: false, error: 'PASSWORD_TOO_SHORT');
    }
    // v2.7.5 (audit X-20): an explicit output path equal to the input used
    // to overwrite the plaintext and then shred the ciphertext, losing both.
    if (outputPath != null && vfs.samePath(outputPath, filePath)) {
      return EncryptResult(success: false, error: 'OUTPUT_SAME_AS_INPUT');
    }

    final decoyPw = options?.decoyPassword;
    final decoyPath = options?.decoyFilePath;
    final duressPw = options?.duressPassword;
    final shred = options?.shredOriginal ?? false;

    // ---- Validate options ----
    if (decoyPw != null && decoyPw.isNotEmpty) {
      if (_passwordTooShort(decoyPw)) {
        return EncryptResult(success: false, error: 'PASSWORD_TOO_SHORT');
      }
      if (decoyPw == password) {
        return EncryptResult(success: false, error: 'DECOY_PW_IDENTICAL');
      }
      if (decoyPath == null || decoyPath.isEmpty) {
        return EncryptResult(success: false, error: 'DECOY_FILE_MISSING');
      }
    }
    if (duressPw != null && duressPw.isNotEmpty) {
      if (_passwordTooShort(duressPw)) {
        return EncryptResult(success: false, error: 'PASSWORD_TOO_SHORT');
      }
      if (duressPw == password || duressPw == decoyPw) {
        return EncryptResult(success: false, error: 'DURESS_PW_IDENTICAL');
      }
    }

    // v2.5.0 (M2): refuse oversized inputs BEFORE loading them, so the
    // user gets a clear message instead of an OOM kill.
    try {
      final srcLen = vfs.lengthOf(filePath);
      if (srcLen > _maxFileBytes) {
        return EncryptResult(success: false, error: 'FILE_TOO_LARGE');
      }
    } catch (_) {
      // fall through - _readFile will surface the IO error
    }

    final fileData = _readFile(filePath);
    if (fileData.isEmpty) {
      return EncryptResult(success: false, error: 'EMPTY_FILE');
    }

    final realPayload = _buildPayload(filePath, fileData);

    // ---- Duress section (random filler when disabled) ----
    // v2.6.0 (V-02): built BEFORE the encrypted partitions because it is
    // now part of their AAD - a duress slot grafted from another file
    // invalidates the real/decoy ciphertext it is attached to.
    final List<int> xsalt;
    final List<int> xhmac;
    if (duressPw != null && duressPw.isNotEmpty) {
      xsalt = await _secureRandom(_saltSize);
      final xvk = await _pbkdf2('$duressPw::V', xsalt, _pbkdf2VIters, 32);
      xhmac = await _hmacSha256(xvk, xsalt);
    } else {
      xsalt = await _secureRandom(_saltSize);
      xhmac = await _secureRandom(_hmacSize);
    }

    // ---- V4 partition lengths (v2.7.10 / AD-01) ----
    // GCM preserves the plaintext length, so every partition's exact L3
    // ciphertext length is known before anything is encrypted. That lets
    // the real partition commit to the decoy partition's length and bytes
    // while it is being sealed - which means the decoy must be built first.
    final realCtLen = realPayload.length + _tagSize * 2;

    // ---- Decoy partition (built FIRST; random filler when disabled) ----
    _Partition decoyPart;
    List<int>? decoyPlain;
    if (decoyPw != null && decoyPw.isNotEmpty) {
      final decoyData = _readFile(decoyPath!);
      if (decoyData.isEmpty) {
        return EncryptResult(success: false, error: 'DECOY_FILE_EMPTY');
      }
      if (decoyData.length > _maxFileBytes) {
        return EncryptResult(success: false, error: 'FILE_TOO_LARGE');
      }
      decoyPlain = decoyData;
      final decoyPayload = _buildPayload(decoyPath, decoyData);
      decoyPart = await _encryptPartitionV4(
        decoyPw,
        decoyPayload,
        'ENCRYPTING_DECOY',
        onProgress,
        headerCtLen: realCtLen,
        decoyCtLen: decoyPayload.length + _tagSize * 2,
        slot: _v4SlotDecoy,
        duressSalt: xsalt,
        duressHmac: xhmac,
      );
    } else {
      // v2.4.0 (H2): size the filler like the real partition so its length
      // cannot be used to infer that no decoy was configured.
      decoyPart = await _randomPartition(targetLen: realCtLen);
    }

    // v2.7.10 (audit AD-01): commit to the whole decoy slot and bind it into
    // the real partition's AAD. Trimming/appending the tail - or flipping any
    // byte in the decoy header, ciphertext or tag - now invalidates the real
    // partition too, so a keyless attacker can no longer break the decoy
    // (deniability) while keeping the real payload decryptable. Files written
    // before 2.7.10 have flags bit0 clear and keep their original AAD.
    final decoyCommit = await _decoyCommit(decoyPart);

    // ---- Real partition (v2.5.0: V4 - authenticated header + HKDF) ----
    // The header stores the REAL partition's L3 ciphertext length, which is
    // the payload plus the two inner GCM tags (L1 and L2), and that exact
    // value is what every layer authenticates as AAD. Using the plaintext
    // length here would make the real partition's AAD disagree with the
    // header on decryption.
    final realPart = await _encryptPartitionV4(
      password,
      realPayload,
      'ENCRYPTING',
      onProgress,
      headerCtLen: realCtLen,
      decoyCtLen: decoyPart.ct.length,
      tailCommit: decoyCommit,
      slot: _v4SlotReal,
      duressSalt: xsalt,
      duressHmac: xhmac,
    );

    // ---- Assemble V4 file ----
    final output = BytesBuilder();
    output.add(utf8.encode(_magicV4));
    output.addByte(_v4LayoutVer);
    output.addByte(_v4Flags);
    _writeU64LE(output, realPart.ct.length);
    output.add(realPart.salt);
    output.add(realPart.n1);
    output.add(realPart.n2);
    output.add(realPart.n3);
    output.add(realPart.hmac);
    output.add(decoyPart.salt);
    output.add(decoyPart.n1);
    output.add(decoyPart.n2);
    output.add(decoyPart.n3);
    output.add(decoyPart.hmac);
    output.add(xsalt);
    output.add(xhmac);
    output.add(realPart.ct);
    output.add(realPart.tag);
    output.add(decoyPart.ct);
    output.add(decoyPart.tag);

    final outPath =
        outputPath ?? await _chooseOutputPath(_encFileName(), filePath);
    _writeFile(outPath, output.toBytes());

    // ---- Optional: shred the original after verifying the output ----
    var shredded = false;
    if (shred) {
      onProgress?.call('SHREDDING');
      final outputOk = await _verifyWrittenV4(
        outPath,
        password,
        decoyPw: (decoyPw != null && decoyPw.isNotEmpty) ? decoyPw : null,
        expected: fileData,
        expectedDecoy: decoyPlain,
      );
      if (outputOk != true) {
        // NEVER destroy the original unless the output is provably valid.
        // v2.7.6 (Y-18): only a definite verification failure (false)
        // deletes the output; null means "could not read it back" -> keep
        // the output and report a distinct I/O error so the caller can tell
        // "verification failed" from "disk read failed" (Z-09).
        if (outputOk == false) {
          try {
            vfs.deleteAt(outPath);
          } catch (_) {}
          return EncryptResult(
            success: false,
            error: 'SHRED_VERIFY_FAILED',
            outputPath: outPath,
          );
        }
        return EncryptResult(
          success: false,
          error: 'VERIFY_IO_ERROR',
          outputPath: outPath,
        );
      }
      await _shredFile(filePath);
      shredded = true;
    }

    return EncryptResult(
      success: true,
      outputPath: outPath,
      outputSize: output.length,
      usedDecoy: decoyPw != null && decoyPw.isNotEmpty,
      usedDuress: duressPw != null && duressPw.isNotEmpty,
      shreddedOriginal: shredded,
    );
  } on RangeError {
    // v2.8.0 (audit AE-01): malformed sizes must not echo internal text.
    return EncryptResult(success: false, error: 'CORRUPT');
  } catch (_) {
    // v2.8.0 (audit AE-01/AE-07): no raw exception text; an unexpected
    // failure here is environmental (disk/permissions), not container damage.
    return EncryptResult(success: false, error: 'IO_ERROR');
  }
}

/// Self-consistency proof of a freshly written V4 file BEFORE the
/// original may be shredded.
///
/// v2.7.2 (audit C-S-2 / fix-02): this used to stop at the header HMAC,
/// so a truncated body or a partially flushed write still passed and the
/// only copy of the plaintext was destroyed. It now re-parses the file
/// the way the decryptor does - header length against the real byte
/// count, the decoy slot present, full GCM tag check on every layer and
/// the inner payload structure - and returns false on any mismatch.
Future<bool?> _verifyWrittenV4(String outPath, String password,
    {String? decoyPw, List<int>? expected, List<int>? expectedDecoy}) async {
  try {
    final data = _readFile(outPath);
    if (detectFormat(data) != fmtV4) return false;
    if (data.length < _v4HeaderLen + _tagSize + _tagSize) return false;

    final layoutVer = data[_v4VerOff];
    if (layoutVer != _v4LayoutVer && layoutVer != _v4LayoutVerLegacy) {
      return false;
    }

    final realCtLen = _readU64LE(data, _v4RealCtLenOff);
    if (realCtLen <= 0) return false;
    final realCtEnd = _v4HeaderLen + realCtLen;
    // Room for [realCt][realTag] plus a non-empty [decoyCt][decoyTag]:
    // every V4 file carries both slots, so anything shorter was cut off.
    if (realCtEnd + _tagSize + _tagSize >= data.length) return false;

    final salt = data.sublist(_v4RealSaltOff, _v4RealSaltOff + _saltSize);
    final n1 = data.sublist(
        _v4RealSaltOff + _saltSize, _v4RealSaltOff + _saltSize + _nonceSize);
    final n2 = data.sublist(_v4RealSaltOff + _saltSize + _nonceSize,
        _v4RealSaltOff + _saltSize + _nonceSize * 2);
    final n3 = data.sublist(_v4RealSaltOff + _saltSize + _nonceSize * 2,
        _v4RealSaltOff + _saltSize + _nonceSize * 3);
    final hmac = data.sublist(_v4RealHmacOff, _v4RealHmacOff + _hmacSize);

    final keys = await _v4VerifyPartition(password, salt, n1, n2, n3, hmac);
    if (keys == null) return false;

    final realCt = data.sublist(_v4HeaderLen, realCtEnd);
    final realTag = data.sublist(realCtEnd, realCtEnd + _tagSize);
    final duressSalt =
        data.sublist(_v4DuressSaltOff, _v4DuressSaltOff + _saltSize);
    final duressHmac =
        data.sublist(_v4DuressHmacOff, _v4DuressHmacOff + _hmacSize);

    // v2.7.10 (AD-01): parse the decoy slot before the real AAD so the new
    // tail-length + commitment fields can be rebuilt exactly as the
    // decryptor does.
    final dSalt = data.sublist(_v4DecoySaltOff, _v4DecoySaltOff + _saltSize);
    final dN1 = data.sublist(
        _v4DecoySaltOff + _saltSize, _v4DecoySaltOff + _saltSize + _nonceSize);
    final dN2 = data.sublist(_v4DecoySaltOff + _saltSize + _nonceSize,
        _v4DecoySaltOff + _saltSize + _nonceSize * 2);
    final dN3 = data.sublist(_v4DecoySaltOff + _saltSize + _nonceSize * 2,
        _v4DecoySaltOff + _saltSize + _nonceSize * 3);
    final dHmac = data.sublist(_v4DecoyHmacOff, _v4DecoyHmacOff + _hmacSize);

    final decoyStart = realCtEnd + _tagSize;
    final decoyCtEnd = data.length - _tagSize;
    final decoyCt = data.sublist(decoyStart, decoyCtEnd);
    final decoyTag = data.sublist(decoyCtEnd);

    final diskFlags = data[_v4FlagsOff];
    final tailBound =
        layoutVer >= _v4LayoutVer && (diskFlags & _v4FlagTailBound) != 0;
    final decoyCtLen = decoyCtEnd - decoyStart;
    final decoyCommit = tailBound
        ? await _decoyCommit(_Partition(
            salt: dSalt,
            n1: dN1,
            n2: dN2,
            n3: dN3,
            hmac: dHmac,
            ct: decoyCt,
            tag: decoyTag,
          ))
        : null;

    final aad = layoutVer >= _v4LayoutVer
        ? _buildV4Aad(
            salt: salt,
            n1: n1,
            n2: n2,
            n3: n3,
            ctLen: realCtLen,
            layoutVer: layoutVer,
            flags: diskFlags,
            slot: _v4SlotReal,
            duressSalt: duressSalt,
            duressHmac: duressHmac,
            decoyCtLen: tailBound ? decoyCtLen : 0,
            tailCommit: decoyCommit,
          )
        : _buildV4Aad(salt: salt, n1: n1, n2: n2, n3: n3, ctLen: realCtLen);

    final internal =
        await _decryptBody(keys, n1, n2, n3, realCt, realTag, aad: aad);
    if (!internal.success) return false;
    // v2.7.5 (audit X-21): "self-consistent" should mean the bytes that
    // came back are the bytes we meant to write, not merely that the
    // container parses. GCM already guarantees this, but assert it.
    if (expected != null && !_constantTimeEq(internal.fileBytes!, expected)) {
      return false;
    }

    // v2.7.5 (audit X-05): the decoy partition must be proven too. The
    // old check only required "the decoy area is non-empty", so a truncated
    // or half-flushed decoy still passed and the original was shredded -
    // permanently losing the plausible-deniability payload.
    if (decoyPw != null && decoyPw.isNotEmpty) {
      final dKeys =
          await _v4VerifyPartition(decoyPw, dSalt, dN1, dN2, dN3, dHmac);
      if (dKeys == null) return false;
      final dAad = layoutVer >= _v4LayoutVer
          ? _buildV4Aad(
              salt: dSalt,
              n1: dN1,
              n2: dN2,
              n3: dN3,
              ctLen: realCtLen,
              layoutVer: layoutVer,
              flags: diskFlags,
              slot: _v4SlotDecoy,
              duressSalt: duressSalt,
              duressHmac: duressHmac,
              decoyCtLen: tailBound ? decoyCtLen : 0,
            )
          : _buildV4Aad(
              salt: dSalt, n1: dN1, n2: dN2, n3: dN3, ctLen: realCtLen);
      final dInternal = await _decryptBody(
          dKeys, dN1, dN2, dN3, decoyCt, decoyTag,
          aad: dAad);
      if (!dInternal.success) return false;
      // v2.7.6 (audit Y-08): compare the recovered decoy plaintext too, not
      // just that its GCM tag verified.
      if (expectedDecoy != null &&
          !_constantTimeEq(dInternal.fileBytes!, expectedDecoy)) {
        return false;
      }
    } else {
      // v2.7.6 (audit Y-01): do NOT re-check a +/-20% ratio here. The
      // filler has a 240-byte floor (_randomPartition), so for small files
      // the ratio legitimately exceeds 1.2 - the old check rejected a
      // perfectly written container and X-06 then deleted it. The bytes
      // were just written by us; only a zero/negative real length is
      // structurally impossible.
      if (realCtLen <= 0) return false;
    }
    return true;
  } catch (_) {
    // v2.7.6 (audit Y-18): an I/O error is not proof that the output is
    // corrupt. Return null ("cannot verify") so the caller keeps the file
    // instead of deleting a possibly good container.
    return null;
  }
}

// ---- Hybrid V3 encryption (v1.6.0, ML-KEM-768) ----

/// Options for the hybrid envelope. At least ONE of [password] /
/// [recipient] must be given; both may be given (dual-channel file:
/// openable with the password OR the recipient's private key).
class HybridEncryptOptions {
  final String? password;
  final VctPublicKey? recipient;
  final bool shredOriginal;
  const HybridEncryptOptions({
    this.password,
    this.recipient,
    this.shredOriginal = false,
  });
}

/// Derive the body key set from the CEK (HMAC-based, mirroring the
/// V2 PBKDF2 key split: three AES keys + one verification key).
Future<_Keys> _v3DeriveBodyKeys(List<int> cek, List<int> salt2) async {
  Future<List<int>> k(String label) =>
      _hmacSha256(cek, utf8.encode(label).followedBy(salt2).toList());
  return _Keys(await k('VCT3::1'), await k('VCT3::2'), await k('VCT3::3'),
      await k('VCT3::V'));
}

/// Encrypt [payload] with the triple-GCM body under CEK-derived keys.
/// Returns the body header material + ciphertext + tag.
Future<
    ({
      List<int> salt2,
      List<int> n1,
      List<int> n2,
      List<int> n3,
      List<int> hmac,
      List<int> ct,
      List<int> tag,
    })> _v3EncryptBody(List<int> cek, List<int> payload) async {
  final salt2 = await _secureRandom(_saltSize);
  final n1 = await _secureRandom(_nonceSize);
  final n2 = await _secureRandom(_nonceSize);
  final n3 = await _secureRandom(_nonceSize);
  final keys = await _v3DeriveBodyKeys(cek, salt2);

  final l1 = await _aesGcmEncrypt(keys.k1, n1, payload);
  final l1b = BytesBuilder()
    ..add(l1.tag)
    ..add(l1.cipherText);
  final l2 = await _aesGcmEncrypt(keys.k2, n2, l1b.toBytes());
  final l2b = BytesBuilder()
    ..add(l2.tag)
    ..add(l2.cipherText);
  final l3 = await _aesGcmEncrypt(keys.k3, n3, l2b.toBytes());

  final hData = BytesBuilder()
    ..add(salt2)
    ..add(n1)
    ..add(n2)
    ..add(n3);
  final hmacVal = await _hmacSha256(keys.vk, hData.toBytes());

  return (
    salt2: salt2,
    n1: n1,
    n2: n2,
    n3: n3,
    hmac: hmacVal,
    ct: l3.cipherText,
    tag: l3.tag,
  );
}

/// Wrap the CEK into both channels and assemble the V3 container.
Future<Uint8List> _v3Assemble({
  required List<int> cek,
  required ({
    List<int> salt2,
    List<int> n1,
    List<int> n2,
    List<int> n3,
    List<int> hmac,
    List<int> ct,
    List<int> tag
  }) enc,
  required bool usePassword,
  required bool useKem,
  String? password,
  VctPublicKey? recipient,
}) async {
  // --- KEM slot ---
  List<int> kemCt, kwNonce, kwCt, kwTag;
  if (useKem) {
    final (ct, ss) = _kem768.encapsulate(recipient!.ek);
    kemCt = ct;
    final wrapK =
        await _hmacSha256(ss, utf8.encode('VCT3::KEM').followedBy(ct).toList());
    final nonce = await _secureRandom(_nonceSize);
    final box = await _aesGcmEncrypt(wrapK, nonce, cek);
    kwNonce = nonce;
    kwCt = box.cipherText;
    kwTag = box.tag;
  } else {
    kemCt = await _secureRandom(_v3KemCtLen);
    kwNonce = await _secureRandom(_nonceSize);
    kwCt = await _secureRandom(32);
    kwTag = await _secureRandom(_tagSize);
  }

  // --- Password slot ---
  List<int> pwSalt, pwNonce, pwCt, pwTag;
  if (usePassword) {
    pwSalt = await _secureRandom(_saltSize);
    final wrap = await _pbkdf2('${password!}::V3', pwSalt, _pbkdf2Iters, 32);
    final nonce = await _secureRandom(_nonceSize);
    final box = await _aesGcmEncrypt(wrap, nonce, cek);
    pwNonce = nonce;
    pwCt = box.cipherText;
    pwTag = box.tag;
  } else {
    pwSalt = await _secureRandom(_saltSize);
    pwNonce = await _secureRandom(_nonceSize);
    pwCt = await _secureRandom(32);
    pwTag = await _secureRandom(_tagSize);
  }

  // v2.7.6 (audit Y-02): always declare BOTH channels (0x03). Older readers
  // treated the bits as advisory and will still open the channel that
  // actually exists; writing 0x00/0x01/0x02 leaked which channels a file
  // had to anyone with the bytes. Now all V3 files look identical.
  const flags = _v3FlagPassword | _v3FlagKem;

  final out = BytesBuilder();
  out.add(utf8.encode(_magicV3));
  out.addByte(_v3LayoutVer);
  out.addByte(flags);
  _writeU64LE(out, enc.ct.length);
  out.add(kemCt);
  out.add(kwNonce);
  out.add(kwCt);
  out.add(kwTag);
  out.add(pwSalt);
  out.add(pwNonce);
  out.add(pwCt);
  out.add(pwTag);
  out.add(enc.salt2);
  out.add(enc.n1);
  out.add(enc.n2);
  out.add(enc.n3);
  out.add(enc.hmac);
  out.add(enc.ct);
  out.add(enc.tag);
  return out.toBytes();
}

final _kem768 = PqcKem.kyber768;

/// Self-consistency proof of a freshly written V3 file BEFORE the
/// original may be shredded: re-read, re-parse, re-check the body HMAC
/// with the CEK we still hold in memory, then decrypt every GCM layer.
///
/// v2.7.2 (audit C-S-2 / fix-02): the HMAC alone accepted a truncated
/// body, so a short write could pass and the plaintext was then wiped.
Future<bool?> _verifyWrittenV3(String outPath, List<int> cek,
    {List<int>? expected}) async {
  try {
    final data = _readFile(outPath);
    if (detectFormat(data) != fmtV3) return false;
    if (data.length < _v3HeaderLen + _tagSize) return false;
    if (data[_v3VerOff] != _v3LayoutVer) return false;

    final ctLen = _readU64LE(data, _v3CtLenOff);
    if (ctLen <= 0) return false;
    final ctEnd = _v3HeaderLen + ctLen;
    if (ctEnd + _tagSize != data.length) return false;

    final salt2 = data.sublist(_v3Salt2Off, _v3Salt2Off + _saltSize);
    final n1 = data.sublist(_v3N1Off, _v3N1Off + _nonceSize);
    final n2 = data.sublist(_v3N1Off + _nonceSize, _v3N1Off + _nonceSize * 2);
    final n3 =
        data.sublist(_v3N1Off + _nonceSize * 2, _v3N1Off + _nonceSize * 3);
    final stored = data.sublist(_v3HmacOff, _v3HmacOff + _hmacSize);

    final keys = await _v3DeriveBodyKeys(cek, salt2);
    final hData = BytesBuilder()
      ..add(salt2)
      ..add(n1)
      ..add(n2)
      ..add(n3);
    final computed = await _hmacSha256(keys.vk, hData.toBytes());
    if (!_constantTimeEq(computed, stored)) return false;

    final bodyCt = data.sublist(_v3HeaderLen, ctEnd);
    final bodyTag = data.sublist(ctEnd, ctEnd + _tagSize);
    final internal = await _decryptBody(keys, n1, n2, n3, bodyCt, bodyTag);
    if (!internal.success) return false;
    // v2.7.5 (audit X-21): compare the recovered plaintext too.
    if (expected != null && !_constantTimeEq(internal.fileBytes!, expected)) {
      return false;
    }
    return true;
  } catch (_) {
    // v2.7.6 (audit Y-18): an I/O error is not proof that the output is
    // corrupt. Return null ("cannot verify") so the caller keeps the file
    // instead of deleting a possibly good container.
    return null;
  }
}

/// Encrypt [filePath] into a V3 hybrid file. At least one channel
/// (password and/or recipient public key) must be active.
Future<EncryptResult> encryptFileHybrid(
  String filePath,
  HybridEncryptOptions options,
  ProgressCallback? onProgress, {
  String? outputPath,
}) async {
  try {
    final password = options.password;
    final recipient = options.recipient;
    final usePassword = password != null && password.isNotEmpty;
    final useKem = recipient != null;

    if (!usePassword && !useKem) {
      return EncryptResult(success: false, error: 'NO_UNLOCK_CHANNEL');
    }
    if (usePassword && _passwordTooShort(password)) {
      return EncryptResult(success: false, error: 'PASSWORD_TOO_SHORT');
    }
    // v2.7.5 (audit X-20): same-input/output guard as encryptFile.
    if (outputPath != null && vfs.samePath(outputPath, filePath)) {
      return EncryptResult(success: false, error: 'OUTPUT_SAME_AS_INPUT');
    }

    // v2.6.0 (V-06): the KEM path used to skip the size ceiling that the
    // password path enforces, so a 512 MB input could be loaded and
    // triple-encrypted (~3 GB peak) on a mobile device. Same limit here.
    try {
      final srcLen = vfs.lengthOf(filePath);
      if (srcLen > _maxFileBytes) {
        return EncryptResult(success: false, error: 'FILE_TOO_LARGE');
      }
    } catch (_) {
      // fall through - _readFile will surface the IO error
    }

    final fileData = _readFile(filePath);
    if (fileData.isEmpty) {
      return EncryptResult(success: false, error: 'EMPTY_FILE');
    }
    final payload = _buildPayload(filePath, fileData);

    // Fresh random CEK - never derived from anything guessable.
    final cek = await _secureRandom(32);

    onProgress?.call('DERIVING');

    // Encapsulate FIRST so an invalid recipient key fails before any
    // expensive body work (also keeps 'ENCRYPTING' semantics intact).
    Uint8List assembled;
    try {
      final enc = await _v3EncryptBody(cek, payload);
      onProgress?.call('ENCRYPTING');
      assembled = await _v3Assemble(
        cek: cek,
        enc: enc,
        usePassword: usePassword,
        useKem: useKem,
        password: password,
        recipient: recipient,
      );
    } on ArgumentError {
      return EncryptResult(success: false, error: 'BAD_KEY_FILE');
    }

    final outPath =
        outputPath ?? await _chooseOutputPath(_encFileName(), filePath);
    _writeFile(outPath, assembled);

    var shredded = false;
    if (options.shredOriginal) {
      onProgress?.call('SHREDDING');
      final ok = await _verifyWrittenV3(outPath, cek, expected: fileData);
      if (ok != true) {
        // v2.7.6 (Y-18): delete only on a definite failure, not on an I/O
        // error; the original is never shredded either way. Distinguish the
        // two to the caller (Z-09).
        if (ok == false) {
          try {
            vfs.deleteAt(outPath);
          } catch (_) {}
          return EncryptResult(
            success: false,
            error: 'SHRED_VERIFY_FAILED',
            outputPath: outPath,
          );
        }
        return EncryptResult(
          success: false,
          error: 'VERIFY_IO_ERROR',
          outputPath: outPath,
        );
      }
      await _shredFile(filePath);
      shredded = true;
    }

    return EncryptResult(
      success: true,
      outputPath: outPath,
      outputSize: assembled.length,
      shreddedOriginal: shredded,
      usedKem: useKem,
    );
  } on RangeError {
    // v2.8.0 (audit AE-01): malformed sizes must not echo internal text.
    return EncryptResult(success: false, error: 'CORRUPT');
  } catch (_) {
    // v2.8.0 (audit AE-01/AE-07): no raw exception text; an unexpected
    // failure here is environmental (disk/permissions), not container damage.
    return EncryptResult(success: false, error: 'IO_ERROR');
  }
}

/// Recover the CEK from the KEM channel with the recipient's private
/// key, then verify + decrypt the body.
Future<DecryptResult> _decryptV3WithKey(
  Uint8List fileData,
  String filePath,
  VctPrivateKey privateKey,
  ProgressCallback? onProgress, {
  String? outputPath,
}) async {
  // v2.7.5 (audit X-01): the plaintext `flags` byte is NOT trusted.
  // v2.7.0 only stopped *displaying* the channel bits; a one-byte flip
  // still re-routed decryption (KEY_NOT_APPLICABLE) and made the file
  // permanently unreadable with the recipient key. Both channels are now
  // tried unconditionally - the KEM wrap has its own GCM tag, so a missing
  // or random slot simply fails authentication. Flags become advisory.
  onProgress?.call('VERIFYING');
  final kemCt = fileData.sublist(_v3KemCtOff, _v3KemCtOff + _v3KemCtLen);
  final ss = privateKey.dk.length == 2400
      ? _kem768.decapsulate(privateKey.dk, kemCt)
      : throw const FormatException('bad dk');
  final wrapK = await _hmacSha256(
      ss, utf8.encode('VCT3::KEM').followedBy(kemCt).toList());
  final kwNonce = fileData.sublist(_v3KwNonceOff, _v3KwNonceOff + _nonceSize);
  final kwCt = fileData.sublist(_v3KwCtOff, _v3KwCtOff + 32);
  final kwTag = fileData.sublist(_v3KwTagOff, _v3KwTagOff + _tagSize);

  List<int> cek;
  try {
    cek = await _aesGcmDecrypt(wrapK, kwNonce, kwCt, kwTag);
  } catch (_) {
    // No KEM channel (random filler) or a corrupted wrap: same answer,
    // exactly as before, but no longer driven by an attacker-writable bit.
    return DecryptResult(success: false, error: 'KEY_NOT_APPLICABLE');
  }

  return await _v3DecryptBody(cek, fileData, filePath, onProgress,
      outputPath: outputPath);
}

/// Shared V3 tail: verify body HMAC under the CEK, decrypt, write out.
Future<DecryptResult> _v3DecryptBody(
  List<int> cek,
  Uint8List fileData,
  String filePath,
  ProgressCallback? onProgress, {
  String? outputPath,
}) async {
  onProgress?.call('VERIFIED');
  onProgress?.call('DECRYPTING');

  final salt2 = fileData.sublist(_v3Salt2Off, _v3Salt2Off + _saltSize);
  final n1 = fileData.sublist(_v3N1Off, _v3N1Off + _nonceSize);
  final n2 = fileData.sublist(_v3N1Off + _nonceSize, _v3N1Off + _nonceSize * 2);
  final n3 =
      fileData.sublist(_v3N1Off + _nonceSize * 2, _v3N1Off + _nonceSize * 3);
  final storedHmac = fileData.sublist(_v3HmacOff, _v3HmacOff + _hmacSize);

  final keys = await _v3DeriveBodyKeys(cek, salt2);
  final hData = BytesBuilder()
    ..add(salt2)
    ..add(n1)
    ..add(n2)
    ..add(n3);
  final computed = await _hmacSha256(keys.vk, hData.toBytes());
  if (!_constantTimeEq(computed, storedHmac)) {
    return DecryptResult(success: false, error: 'CORRUPT');
  }

  final ctLen = _readU64LE(fileData, _v3CtLenOff);
  final bodyStart = _v3HeaderLen;
  final ctEnd = bodyStart + ctLen;
  // v2.7.10 (audit AD-10): the plaintext ctLen does not enter the body HMAC,
  // and the old `>` test silently ignored ANY bytes after the GCM tag -
  // letting a file carry hidden payloads / watermarks past a type check.
  // v2.8.0 (audit AE-08): report the extra bytes distinctly so the user knows
  // the container is intact but has trailing data, instead of "corrupt".
  if (ctLen <= 0 || ctEnd + _tagSize > fileData.length) {
    return DecryptResult(success: false, error: 'CORRUPT');
  }
  if (ctEnd + _tagSize < fileData.length) {
    return DecryptResult(success: false, error: 'TRAILING_DATA');
  }
  final bodyCt = fileData.sublist(bodyStart, ctEnd);
  final bodyTag = fileData.sublist(ctEnd, ctEnd + _tagSize);

  final internal = await _decryptBody(keys, n1, n2, n3, bodyCt, bodyTag);
  if (!internal.success) {
    return DecryptResult(success: false, error: internal.error);
  }
  return await _writeDecrypted(filePath, internal, outputPath: outputPath);
}

/// Decrypt a V3 file with the password channel.
Future<DecryptResult> _decryptV3WithPassword(
  Uint8List fileData,
  String filePath,
  String password,
  ProgressCallback? onProgress, {
  String? outputPath,
}) async {
  // v2.7.5 (audit X-01): ignore the plaintext flags byte. Always run the
  // full PBKDF2 and attempt the password wrap; the GCM tag decides. A
  // flipped channel bit can no longer force KEY_REQUIRED, and a wrong
  // password on a key-only file now reads as WRONG_PASSWORD instead of
  // leaking "this file has no password channel".
  onProgress?.call('DERIVING');

  final pwSalt = fileData.sublist(_v3PwSaltOff, _v3PwSaltOff + _saltSize);
  final wrap = await _pbkdf2('${password}::V3', pwSalt, _pbkdf2Iters, 32);

  final pwNonce = fileData.sublist(_v3PwNonceOff, _v3PwNonceOff + _nonceSize);
  final pwCt = fileData.sublist(_v3PwCtOff, _v3PwCtOff + 32);
  final pwTag = fileData.sublist(_v3PwTagOff, _v3PwTagOff + _tagSize);
  try {
    final cek = await _aesGcmDecrypt(wrap, pwNonce, pwCt, pwTag);
    return await _v3DecryptBody(cek, fileData, filePath, onProgress,
        outputPath: outputPath);
  } on SecretBoxAuthenticationError {
    return DecryptResult(success: false, error: 'WRONG_PASSWORD');
  } on ArgumentError {
    return DecryptResult(success: false, error: 'CORRUPT');
  } on FormatException {
    return DecryptResult(success: false, error: 'CORRUPT');
  } on StateError {
    return DecryptResult(success: false, error: 'CORRUPT');
  } catch (_) {
    // v3.0.2 (AF-01) / v3.0.3 (AI-06): body/auth failures are returned as
    // CORRUPT by the helpers; remaining exceptions are I/O or environment.
    return DecryptResult(success: false, error: 'IO_ERROR');
  }
}

/// Public: decrypt a V3 file using a private key object (already
/// unwrapped from its .vctkey container by the UI layer).
Future<DecryptResult> decryptFileWithKey(
  String filePath,
  VctPrivateKey privateKey,
  ProgressCallback? onProgress, {
  String? outputPath,
}) async {
  try {
    // v2.7.6 (audit Y-06): decrypt had no same-path guard at all, so an
    // explicit output equal to the .VCT overwrote the container itself.
    if (outputPath != null && vfs.samePath(outputPath, filePath)) {
      return DecryptResult(success: false, error: 'OUTPUT_SAME_AS_INPUT');
    }
    // v3.0.0: V5 files are decrypted with the streaming engine.
    final probe = vfs.readPrefix(filePath, 12);
    final probeFmt = detectFormat(probe);
    if (probeFmt == fmtV5) {
      try {
        final r = await v5.v5DecryptKey(
          filePath,
          privateKey,
          outputPath: outputPath,
          onProgress: onProgress,
        );
        return DecryptResult(
          success: true,
          outputPath: r.outputPath,
          originalName: r.originalName,
          outputSize: r.outputSize,
          isDecoy: r.isDecoy,
        );
      } on v5.V5Exception catch (e) {
        return DecryptResult(success: false, error: e.code);
      } on RangeError {
        return DecryptResult(success: false, error: 'CORRUPT');
      } on FormatException {
        return DecryptResult(success: false, error: 'BAD_KEY_FILE');
      } on ArgumentError {
        return DecryptResult(success: false, error: 'BAD_KEY_FILE');
      } catch (_) {
        return DecryptResult(success: false, error: 'IO_ERROR');
      }
    }
    if (probeFmt == fmtNone) {
      return DecryptResult(success: false, error: 'NOT_VCT');
    }
    // v2.6.0 (V-06): same ceiling as the password decrypt path.
    try {
      final srcLen = vfs.lengthOf(filePath);
      if (srcLen > _maxVctBytes) {
        return DecryptResult(success: false, error: 'FILE_TOO_LARGE');
      }
    } catch (_) {
      // fall through - _readFile will surface the IO error
    }
    final fileData = _readFile(filePath);
    final format = detectFormat(fileData);
    if (format == fmtNone) {
      return DecryptResult(success: false, error: 'NOT_VCT');
    }
    if (format != fmtV3) {
      return DecryptResult(success: false, error: 'KEY_NOT_APPLICABLE');
    }
    if (fileData.length < _v3HeaderLen + _tagSize) {
      return DecryptResult(success: false, error: 'FILE_TOO_SMALL');
    }
    if (fileData[_v3VerOff] != _v3LayoutVer) {
      return DecryptResult(success: false, error: 'UNSUPPORTED_FORMAT');
    }
    return await _decryptV3WithKey(fileData, filePath, privateKey, onProgress,
        outputPath: outputPath);
  } on FormatException {
    return DecryptResult(success: false, error: 'BAD_KEY_FILE');
  } on RangeError {
    return DecryptResult(success: false, error: 'CORRUPT');
  } on ArgumentError {
    return DecryptResult(success: false, error: 'BAD_KEY_FILE');
  } on StateError {
    return DecryptResult(success: false, error: 'CORRUPT');
  } catch (_) {
    // v2.8.0 (audit AE-01/AE-07): key-based decryption is the most common
    // path for foreign containers, so it must not leak exception text either.
    return DecryptResult(success: false, error: 'IO_ERROR');
  }
}

// ---- Decryption ----

Future<DecryptResult> _decryptV2(
  Uint8List fileData,
  String filePath,
  String password,
  ProgressCallback? onProgress, {
  String? outputPath,
}) async {
  if (fileData.length < _v2HeaderLen + _tagSize + _tagSize) {
    return DecryptResult(success: false, error: 'FILE_TOO_SMALL');
  }

  // ---- Parse header ----
  final realCtLen = _readU64LE(fileData, _v2RealCtLenOff);

  final realSalt = fileData.sublist(_v2RealSaltOff, _v2RealSaltOff + _saltSize);
  final realN1 = fileData.sublist(
      _v2RealSaltOff + _saltSize, _v2RealSaltOff + _saltSize + _nonceSize);
  final realN2 = fileData.sublist(_v2RealSaltOff + _saltSize + _nonceSize,
      _v2RealSaltOff + _saltSize + _nonceSize * 2);
  final realN3 = fileData.sublist(_v2RealSaltOff + _saltSize + _nonceSize * 2,
      _v2RealSaltOff + _saltSize + _nonceSize * 3);
  final realHmac = fileData.sublist(_v2RealHmacOff, _v2RealHmacOff + _hmacSize);

  final decoySalt =
      fileData.sublist(_v2DecoySaltOff, _v2DecoySaltOff + _saltSize);
  final decoyN1 = fileData.sublist(
      _v2DecoySaltOff + _saltSize, _v2DecoySaltOff + _saltSize + _nonceSize);
  final decoyN2 = fileData.sublist(_v2DecoySaltOff + _saltSize + _nonceSize,
      _v2DecoySaltOff + _saltSize + _nonceSize * 2);
  final decoyN3 = fileData.sublist(_v2DecoySaltOff + _saltSize + _nonceSize * 2,
      _v2DecoySaltOff + _saltSize + _nonceSize * 3);
  final decoyHmac =
      fileData.sublist(_v2DecoyHmacOff, _v2DecoyHmacOff + _hmacSize);

  final duressSalt =
      fileData.sublist(_v2DuressSaltOff, _v2DuressSaltOff + _saltSize);
  final duressHmac =
      fileData.sublist(_v2DuressHmacOff, _v2DuressHmacOff + _hmacSize);

  // ---- Parse body: [realCt][realTag][decoyCt][decoyTag] ----
  final bodyStart = _v2HeaderLen;
  final realCtEnd = bodyStart + realCtLen;
  if (realCtLen <= 0 ||
      realCtEnd + _tagSize > fileData.length ||
      // v2.7.5 (audit X-16): the decoy partition must carry at least its
      // own tag, so an exactly-empty decoy is corrupt too (was `>` here but
      // `>=` elsewhere).
      realCtEnd + _tagSize + _tagSize >= fileData.length) {
    return DecryptResult(success: false, error: 'CORRUPT');
  }
  final realCt = fileData.sublist(bodyStart, realCtEnd);
  final realTag = fileData.sublist(realCtEnd, realCtEnd + _tagSize);
  final decoyStart = realCtEnd + _tagSize;
  final decoyCtEnd = fileData.length - _tagSize;
  final decoyCt = fileData.sublist(decoyStart, decoyCtEnd);
  final decoyTag = fileData.sublist(decoyCtEnd);

  onProgress?.call('VERIFYING');

  // ---- Uniform 3-way verification (constant work, no timing leak) ----
  final realOk = await _verifyPartitionHmac(
      password, realSalt, realN1, realN2, realN3, realHmac);
  final decoyOk = await _verifyPartitionHmac(
      password, decoySalt, decoyN1, decoyN2, decoyN3, decoyHmac);
  final duressOk = await _verifyDuressHmac(password, duressSalt, duressHmac);

  // ---- Real password ----
  if (realOk) {
    onProgress?.call('VERIFIED');
    onProgress?.call('DECRYPTING');
    final keys = await _deriveBodyKeys(password, realSalt);
    final internal =
        await _decryptBody(keys, realN1, realN2, realN3, realCt, realTag);
    if (!internal.success) {
      return DecryptResult(success: false, error: internal.error);
    }
    return await _writeDecrypted(filePath, internal, outputPath: outputPath);
  }

  // ---- Decoy password (identical success behavior - deniability) ----
  if (decoyOk) {
    onProgress?.call('VERIFIED');
    onProgress?.call('DECRYPTING');
    final keys = await _deriveBodyKeys(password, decoySalt);
    final internal =
        await _decryptBody(keys, decoyN1, decoyN2, decoyN3, decoyCt, decoyTag);
    if (!internal.success) {
      return DecryptResult(success: false, error: internal.error);
    }
    final result =
        await _writeDecrypted(filePath, internal, outputPath: outputPath);
    return DecryptResult(
      success: true,
      outputPath: result.outputPath,
      originalName: result.originalName,
      outputSize: result.outputSize,
      isDecoy: true,
    );
  }

  // ---- Duress password: permanently destroy the file ----
  if (duressOk) {
    // V-13: bounded I/O so the trigger is not distinguishable by disk
    // activity proportional to the container size.
    await _shredFile(filePath, quick: true);
    // Return the same error as a wrong password on purpose:
    // observers must not be able to tell that duress was triggered.
    return DecryptResult(
      success: false,
      error: 'WRONG_PASSWORD',
      duressTriggered: true,
    );
  }

  return DecryptResult(success: false, error: 'WRONG_PASSWORD');
}

/// Decrypt a V4 file (authenticated header, HKDF-split keys).
Future<DecryptResult> _decryptV4(
  Uint8List fileData,
  String filePath,
  String password,
  ProgressCallback? onProgress, {
  String? outputPath,
}) async {
  if (fileData.length < _v4HeaderLen + _tagSize + _tagSize) {
    return DecryptResult(success: false, error: 'FILE_TOO_SMALL');
  }
  final layoutVer = fileData[_v4VerOff];
  if (layoutVer != _v4LayoutVer && layoutVer != _v4LayoutVerLegacy) {
    return DecryptResult(success: false, error: 'UNSUPPORTED_FORMAT');
  }

  // ---- Parse header ----
  final realCtLen = _readU64LE(fileData, _v4RealCtLenOff);

  final realSalt = fileData.sublist(_v4RealSaltOff, _v4RealSaltOff + _saltSize);
  final realN1 = fileData.sublist(
      _v4RealSaltOff + _saltSize, _v4RealSaltOff + _saltSize + _nonceSize);
  final realN2 = fileData.sublist(_v4RealSaltOff + _saltSize + _nonceSize,
      _v4RealSaltOff + _saltSize + _nonceSize * 2);
  final realN3 = fileData.sublist(_v4RealSaltOff + _saltSize + _nonceSize * 2,
      _v4RealSaltOff + _saltSize + _nonceSize * 3);
  final realHmac = fileData.sublist(_v4RealHmacOff, _v4RealHmacOff + _hmacSize);

  final decoySalt =
      fileData.sublist(_v4DecoySaltOff, _v4DecoySaltOff + _saltSize);
  final decoyN1 = fileData.sublist(
      _v4DecoySaltOff + _saltSize, _v4DecoySaltOff + _saltSize + _nonceSize);
  final decoyN2 = fileData.sublist(_v4DecoySaltOff + _saltSize + _nonceSize,
      _v4DecoySaltOff + _saltSize + _nonceSize * 2);
  final decoyN3 = fileData.sublist(_v4DecoySaltOff + _saltSize + _nonceSize * 2,
      _v4DecoySaltOff + _saltSize + _nonceSize * 3);
  final decoyHmac =
      fileData.sublist(_v4DecoyHmacOff, _v4DecoyHmacOff + _hmacSize);

  final duressSalt =
      fileData.sublist(_v4DuressSaltOff, _v4DuressSaltOff + _saltSize);
  final duressHmac =
      fileData.sublist(_v4DuressHmacOff, _v4DuressHmacOff + _hmacSize);

  // ---- Parse body: [realCt][realTag][decoyCt][decoyTag] ----
  final bodyStart = _v4HeaderLen;
  final realCtEnd = bodyStart + realCtLen;
  if (realCtLen <= 0 ||
      realCtEnd + _tagSize > fileData.length ||
      // v2.7.5 (audit X-16): the decoy partition must carry at least its
      // own tag, so an exactly-empty decoy is corrupt too (was `>` here but
      // `>=` elsewhere).
      realCtEnd + _tagSize + _tagSize >= fileData.length) {
    return DecryptResult(success: false, error: 'CORRUPT');
  }
  final realCt = fileData.sublist(bodyStart, realCtEnd);
  final realTag = fileData.sublist(realCtEnd, realCtEnd + _tagSize);
  final decoyStart = realCtEnd + _tagSize;
  final decoyCtEnd = fileData.length - _tagSize;
  final decoyCt = fileData.sublist(decoyStart, decoyCtEnd);
  final decoyTag = fileData.sublist(decoyCtEnd);

  // The header fields a parser trusts are authenticated as AAD, so a
  // forged realCtLen now fails GCM instead of steering decryption.
  // v2.6.0 (V-01/V-02/V-10): layout 0x02 also authenticates the slot id,
  // the on-disk flags byte and the duress slot. Legacy 0x01 files keep
  // their original AAD so they still open.
  final diskFlags = fileData[_v4FlagsOff];
  // v2.7.10 (AD-01): for flag-bound files the real AAD also covers the
  // decoy length and a digest of the whole decoy slot, so a keyless edit of
  // the tail invalidates the real partition too. Older files (bit clear)
  // keep their original AAD and still open.
  final tailBound =
      layoutVer >= _v4LayoutVer && (diskFlags & _v4FlagTailBound) != 0;
  final decoyCtLen = decoyCtEnd - decoyStart;
  final decoyCommit = tailBound
      ? await _decoyCommit(_Partition(
          salt: decoySalt,
          n1: decoyN1,
          n2: decoyN2,
          n3: decoyN3,
          hmac: decoyHmac,
          ct: decoyCt,
          tag: decoyTag,
        ))
      : null;
  List<int> aadFor(
      int slot, List<int> salt, List<int> n1, List<int> n2, List<int> n3) {
    if (layoutVer >= _v4LayoutVer) {
      return _buildV4Aad(
        salt: salt,
        n1: n1,
        n2: n2,
        n3: n3,
        ctLen: realCtLen,
        layoutVer: layoutVer,
        flags: diskFlags,
        slot: slot,
        duressSalt: duressSalt,
        duressHmac: duressHmac,
        decoyCtLen: tailBound ? decoyCtLen : 0,
        tailCommit: (tailBound && slot == _v4SlotReal) ? decoyCommit : null,
      );
    }
    return _buildV4Aad(salt: salt, n1: n1, n2: n2, n3: n3, ctLen: realCtLen);
  }

  final realAad = aadFor(_v4SlotReal, realSalt, realN1, realN2, realN3);
  final decoyAad = aadFor(_v4SlotDecoy, decoySalt, decoyN1, decoyN2, decoyN3);

  onProgress?.call('VERIFYING');

  // ---- Uniform 3-way verification (constant work, no timing leak) ----
  final realKeys = await _v4VerifyPartition(
      password, realSalt, realN1, realN2, realN3, realHmac);
  final decoyKeys = await _v4VerifyPartition(
      password, decoySalt, decoyN1, decoyN2, decoyN3, decoyHmac);
  final duressOk = await _verifyDuressHmac(password, duressSalt, duressHmac);

  // ---- Real password ----
  if (realKeys != null) {
    onProgress?.call('VERIFIED');
    onProgress?.call('DECRYPTING');
    final internal = await _decryptBody(
        realKeys, realN1, realN2, realN3, realCt, realTag,
        aad: realAad);
    if (!internal.success) {
      return DecryptResult(success: false, error: internal.error);
    }
    return await _writeDecrypted(filePath, internal, outputPath: outputPath);
  }

  // ---- Decoy password (identical success behavior - deniability) ----
  if (decoyKeys != null) {
    onProgress?.call('VERIFIED');
    onProgress?.call('DECRYPTING');
    final internal = await _decryptBody(
        decoyKeys, decoyN1, decoyN2, decoyN3, decoyCt, decoyTag,
        aad: decoyAad);
    if (!internal.success) {
      return DecryptResult(success: false, error: internal.error);
    }
    final result =
        await _writeDecrypted(filePath, internal, outputPath: outputPath);
    return DecryptResult(
      success: true,
      outputPath: result.outputPath,
      originalName: result.originalName,
      outputSize: result.outputSize,
      isDecoy: true,
    );
  }

  // ---- Duress password: permanently destroy the file ----
  if (duressOk) {
    // V-13: bounded I/O so the trigger is not distinguishable by disk
    // activity proportional to the container size.
    await _shredFile(filePath, quick: true);
    // Same error as a wrong password on purpose: observers must not be
    // able to tell that duress was triggered.
    return DecryptResult(
      success: false,
      error: 'WRONG_PASSWORD',
      duressTriggered: true,
    );
  }

  return DecryptResult(success: false, error: 'WRONG_PASSWORD');
}

/// Pure V1 password verification (no decrypt) for [magicLen] (12 or 11).
///
/// Always runs both the current (600K) and legacy (10K) PBKDF2 iteration
/// counts and ORs the constant-time results, exactly as [_decryptV1] used
/// to inline. Returns false on any size/structure problem or a password
/// miss. The V1 branch of [decryptFile] calls this for BOTH offsets before
/// deciding which to decrypt, so a correct and a wrong password do the
/// same PBKDF2 work — the old retry pattern ran a second full verify only
/// on a miss, leaking correct-vs-wrong by ~2x (finding NEW-02).
Future<bool> _verifyV1(
    Uint8List fileData, String password, int magicLen) async {
  final minSize = magicLen + _saltSize + _nonceSize * 3 + _hmacSize + _tagSize;
  if (fileData.length < minSize) return false;
  var pos = magicLen;
  final salt = fileData.sublist(pos, pos + _saltSize);
  pos += _saltSize;
  final n1 = fileData.sublist(pos, pos + _nonceSize);
  pos += _nonceSize;
  final n2 = fileData.sublist(pos, pos + _nonceSize);
  pos += _nonceSize;
  final n3 = fileData.sublist(pos, pos + _nonceSize);
  pos += _nonceSize;
  final storedHmac = fileData.sublist(pos, pos + _hmacSize);
  pos += _hmacSize;
  if (fileData.length - pos - _tagSize <= 0) return false;

  final vk = await _pbkdf2('$password::V', salt, _pbkdf2VIters, 32);
  final hb = BytesBuilder()
    ..add(salt)
    ..add(n1)
    ..add(n2)
    ..add(n3);
  final computed = await _hmacSha256(vk, hb.toBytes());
  final legacyVk = await _pbkdf2('$password::V', salt, _pbkdf2VItersLegacy, 32);
  final legacyComputed = await _hmacSha256(legacyVk, hb.toBytes());
  return _constantTimeEq(computed, storedHmac) ||
      _constantTimeEq(legacyComputed, storedHmac);
}

/// Decrypt a V1 file (12-byte magic, or 11-byte buggy-old format).
///
/// When [preVerified] is true the caller has already confirmed the
/// password against [magicLen] via [_verifyV1], so the PBKDF2 verify is
/// skipped here. See the V1 branch in [decryptFile] for why (NEW-02).
Future<DecryptResult> _decryptV1(
  Uint8List fileData,
  String filePath,
  String password,
  int magicLen,
  ProgressCallback? onProgress, {
  String? outputPath,
  bool preVerified = false,
}) async {
  final minSize = magicLen + _saltSize + _nonceSize * 3 + _hmacSize + _tagSize;
  if (fileData.length < minSize) {
    return DecryptResult(success: false, error: 'FILE_TOO_SMALL');
  }

  var pos = magicLen;
  final salt = fileData.sublist(pos, pos + _saltSize);
  pos += _saltSize;
  final n1 = fileData.sublist(pos, pos + _nonceSize);
  pos += _nonceSize;
  final n2 = fileData.sublist(pos, pos + _nonceSize);
  pos += _nonceSize;
  final n3 = fileData.sublist(pos, pos + _nonceSize);
  pos += _nonceSize;
  // Skip the header HMAC: it is verified (against the derived key) inside
  // _verifyV1, which reads its own copy at this same offset.
  pos += _hmacSize;

  final l3CtLen = fileData.length - pos - _tagSize;
  if (l3CtLen <= 0) {
    return DecryptResult(success: false, error: 'CORRUPT');
  }
  final l3Ct = fileData.sublist(pos, pos + l3CtLen);
  final t3 = fileData.sublist(pos + l3CtLen, pos + l3CtLen + _tagSize);

  // v2.7.7 (finding NEW-02): the verify logic lives in [_verifyV1]; when
  // the caller already verified both magicLen offsets (to keep hit/miss
  // work equal), skip the redundant PBKDF2 round here.
  if (!preVerified) {
    onProgress?.call('VERIFYING');
    if (!await _verifyV1(fileData, password, magicLen)) {
      return DecryptResult(success: false, error: 'WRONG_PASSWORD');
    }
  }

  onProgress?.call('VERIFIED');
  onProgress?.call('DECRYPTING');

  final keys = await _deriveBodyKeys(password, salt);
  final internal = await _decryptBody(keys, n1, n2, n3, l3Ct, t3);
  if (!internal.success) {
    return DecryptResult(success: false, error: internal.error);
  }
  return await _writeDecrypted(filePath, internal, outputPath: outputPath);
}

Future<DecryptResult> decryptFile(
  String filePath,
  String password,
  ProgressCallback? onProgress, {
  String? outputPath,
}) async {
  try {
    // v2.7.6 (audit Y-06): same-path guard on the password path too.
    if (outputPath != null && vfs.samePath(outputPath, filePath)) {
      return DecryptResult(success: false, error: 'OUTPUT_SAME_AS_INPUT');
    }
    // v3.0.0: V5 is detected from the magic prefix and decrypted with the
    // streaming engine - no whole-file read, no 160 MB ceiling.
    final probe = vfs.readPrefix(filePath, 12);
    final probeFmt = detectFormat(probe);
    if (probeFmt == fmtV5) {
      try {
        final r = await v5.v5DecryptPassword(
          filePath,
          password,
          outputPath: outputPath,
          onProgress: onProgress,
        );
        return DecryptResult(
          success: true,
          outputPath: r.outputPath,
          originalName: r.originalName,
          outputSize: r.outputSize,
          isDecoy: r.isDecoy,
        );
      } on v5.V5Exception catch (e) {
        return DecryptResult(
          success: false,
          error: e.code,
          duressTriggered: e.duressTriggered,
        );
      } on ArgumentError {
        return DecryptResult(success: false, error: 'CORRUPT');
      } on FormatException {
        return DecryptResult(success: false, error: 'CORRUPT');
      } on StateError {
        return DecryptResult(success: false, error: 'CORRUPT');
      } catch (_) {
        return DecryptResult(success: false, error: 'IO_ERROR');
      }
    }
    if (probeFmt == fmtNone) {
      return DecryptResult(success: false, error: 'NOT_VCT');
    }
    // v2.5.0 (M2): refuse a container that cannot fit comfortably in memory.
    try {
      if (vfs.lengthOf(filePath) > _maxVctBytes) {
        return DecryptResult(success: false, error: 'FILE_TOO_LARGE');
      }
    } catch (_) {
      // fall through - _readFile will surface the IO error
    }
    final fileData = _readFile(filePath);
    final format = detectFormat(fileData);

    if (format == fmtNone) {
      return DecryptResult(success: false, error: 'NOT_VCT');
    }

    if (format == fmtV3) {
      if (fileData.length < _v3HeaderLen + _tagSize) {
        return DecryptResult(success: false, error: 'FILE_TOO_SMALL');
      }
      if (fileData[_v3VerOff] != _v3LayoutVer) {
        return DecryptResult(success: false, error: 'UNSUPPORTED_FORMAT');
      }
      return await _decryptV3WithPassword(
          fileData, filePath, password, onProgress,
          outputPath: outputPath);
    }

    if (format == fmtV4) {
      return await _decryptV4(fileData, filePath, password, onProgress,
          outputPath: outputPath);
    }

    if (format == fmtV2) {
      return await _decryptV2(fileData, filePath, password, onProgress,
          outputPath: outputPath);
    }

    if (format == fmtV1 || format == fmtV1Old) {
      // NEW-02: verify BOTH magicLen offsets before deciding. The old code
      // tried 12 first and only retried 11 on a WRONG_PASSWORD miss, so a
      // miss did ~2x the PBKDF2 work of a hit — a correct-vs-wrong timing
      // leak on V1 (the only format with this retry). Running both verifies
      // unconditionally makes hit and miss do identical work.
      final ok12 = await _verifyV1(fileData, password, 12);
      final ok11 = await _verifyV1(fileData, password, 11);
      if (!ok12 && !ok11) {
        return DecryptResult(success: false, error: 'WRONG_PASSWORD');
      }
      final magicLen = ok12 ? 12 : 11;
      return await _decryptV1(
          fileData, filePath, password, magicLen, onProgress,
          outputPath: outputPath, preVerified: true);
    }

    // Should be unreachable: every non-None format is handled above.
    return DecryptResult(success: false, error: 'NOT_VCT');
  } on ArgumentError {
    // v2.7.10 (audit AD-06): malformed length fields used to surface a raw
    // Dart RangeError (internal type/index details) in the UI. Report the
    // same neutral CORRUPT as every other structural failure.
    // v3.0.3 (AI-06): classify by exception type - RangeError/ArgumentError,
    // FormatException and StateError from parsers are structural; only the
    // remaining environment/I/O failures become IO_ERROR.
    return DecryptResult(success: false, error: 'CORRUPT');
  } on FormatException {
    return DecryptResult(success: false, error: 'CORRUPT');
  } on StateError {
    return DecryptResult(success: false, error: 'CORRUPT');
  } catch (_) {
    // v2.7.10 (audit AD-06): never echo internal exception text - it can
    // contain paths or type names.
    return DecryptResult(success: false, error: 'IO_ERROR');
  }
}

// ---- Secure Notes (v1.5.0) ----

/// Marker prefix for the embedded payload name of Secure Notes. The note
/// itself is a completely ordinary VCT file - the marker only lets the
/// Notes screen recognize its own notes.
const noteNamePrefix = 'VCTCrypt-Note-';

/// Encrypt an in-memory text note into a normal .VCT file (format-
/// compatible with every VCTCrypt release and the CLI).
///
/// [outputPath] is REQUIRED on desktop (chosen via the save dialog); on
/// mobile leave it null and the output lands in Documents like a regular
/// encryption.
Future<EncryptResult> encryptText(
  String text,
  String password,
  ProgressCallback? onProgress, {
  EncryptOptions? options,
  String? outputPath,
}) async {
  // v2.6.0 (V-04): the plaintext hand-off file used to live in the shared
  // temp directory under a predictable name (VCTCrypt-Note-YYYYMMDD-HHMMSS
  // .txt), so any local process could poll that exact path during the
  // ~1 s PBKDF2 window - or pre-plant a symlink. Now the note goes into a
  // user-private 0700 subdirectory under a random 128-bit name, created
  // with O_EXCL so an existing file/symlink cannot be reused.
  // The web build keeps the same logical flow entirely in memory.
  final tempPath = await vfs.createTempText(text);
  try {
    return await encryptFile(
      tempPath,
      password,
      onProgress,
      options: options,
      outputPath: outputPath,
    );
  } finally {
    // v2.5.0 (M1): the plaintext note is shredded, not merely unlinked.
    if (vfs.existsAt(tempPath)) {
      try {
        await _shredFile(tempPath);
      } catch (_) {}
    }
  }
}

/// Result of [decryptFileToText]: the note text plus the flags the UI
/// needs for identical-success decoy handling.
class TextDecryptResult {
  final bool success;
  final String? text;
  final String? originalName;
  final String? error;
  final bool isDecoy;
  final bool duressTriggered;
  const TextDecryptResult({
    this.success = false,
    this.text,
    this.originalName,
    this.error,
    this.isDecoy = false,
    this.duressTriggered = false,
  });
}

/// Decrypt a .VCT file to TEXT in memory. The plaintext is written to a
/// temporary location ONLY transiently, then shredded - it never lands
/// in Documents / next to the .VCT file. Nothing is left on disk.
Future<TextDecryptResult> decryptFileToText(
  String vctPath,
  String password,
  ProgressCallback? onProgress,
) async {
  final tempPath = vfs.tempPath(
    'vctcrypt_textout_${DateTime.now().microsecondsSinceEpoch}.tmp',
  );
  try {
    final result = await decryptFile(
      vctPath,
      password,
      onProgress,
      outputPath: tempPath,
    );
    if (!result.success) {
      return TextDecryptResult(
        success: false,
        error: result.error,
        duressTriggered: result.duressTriggered,
      );
    }
    final text = utf8.decode(vfs.readBytes(tempPath), allowMalformed: false);
    return TextDecryptResult(
      success: true,
      text: text,
      originalName: result.originalName,
      isDecoy: result.isDecoy,
    );
  } on FormatException {
    // v2.8.0 (self-found): allowMalformed used to swallow invalid UTF-8, so
    // NOT_TEXT was dead code and binary files surfaced as mojibake "notes".
    // Strict decoding now rejects them with the intended message.
    return TextDecryptResult(success: false, error: 'NOT_TEXT');
  } on RangeError {
    return TextDecryptResult(success: false, error: 'CORRUPT');
  } catch (_) {
    return TextDecryptResult(success: false, error: 'IO_ERROR');
  } finally {
    if (vfs.existsAt(tempPath)) {
      try {
        await _shredFile(tempPath);
      } catch (_) {}
    }
  }
}
