/// Fast pure-Dart AES-256-GCM (v3.0.0).
///
/// The `cryptography` package's DartAesGcm computes GHASH bit-by-bit (128
/// iterations per 16-byte block), which caps throughput at ~6 MB/s. V5
/// encrypts whole files chunk by chunk, so this implementation uses:
///   * table-driven AES rounds (T-tables generated once from the S-box),
///   * a 4-bit windowed GHASH (32 table lookups per block).
///
/// It is pure Dart and web-safe (all arithmetic stays in 32-bit lanes), so
/// the CLI and the GUI produce byte-identical ciphertexts. Correctness is
/// pinned by NIST known-answer vectors and cross-checks against
/// `cryptography` in test/fast_gcm_test.dart.
library;

import 'dart:typed_data';

class GcmAuthError implements Exception {
  const GcmAuthError();
}

const _sbox = <int>[
  0x63,
  0x7c,
  0x77,
  0x7b,
  0xf2,
  0x6b,
  0x6f,
  0xc5,
  0x30,
  0x01,
  0x67,
  0x2b,
  0xfe,
  0xd7,
  0xab,
  0x76,
  0xca,
  0x82,
  0xc9,
  0x7d,
  0xfa,
  0x59,
  0x47,
  0xf0,
  0xad,
  0xd4,
  0xa2,
  0xaf,
  0x9c,
  0xa4,
  0x72,
  0xc0,
  0xb7,
  0xfd,
  0x93,
  0x26,
  0x36,
  0x3f,
  0xf7,
  0xcc,
  0x34,
  0xa5,
  0xe5,
  0xf1,
  0x71,
  0xd8,
  0x31,
  0x15,
  0x04,
  0xc7,
  0x23,
  0xc3,
  0x18,
  0x96,
  0x05,
  0x9a,
  0x07,
  0x12,
  0x80,
  0xe2,
  0xeb,
  0x27,
  0xb2,
  0x75,
  0x09,
  0x83,
  0x2c,
  0x1a,
  0x1b,
  0x6e,
  0x5a,
  0xa0,
  0x52,
  0x3b,
  0xd6,
  0xb3,
  0x29,
  0xe3,
  0x2f,
  0x84,
  0x53,
  0xd1,
  0x00,
  0xed,
  0x20,
  0xfc,
  0xb1,
  0x5b,
  0x6a,
  0xcb,
  0xbe,
  0x39,
  0x4a,
  0x4c,
  0x58,
  0xcf,
  0xd0,
  0xef,
  0xaa,
  0xfb,
  0x43,
  0x4d,
  0x33,
  0x85,
  0x45,
  0xf9,
  0x02,
  0x7f,
  0x50,
  0x3c,
  0x9f,
  0xa8,
  0x51,
  0xa3,
  0x40,
  0x8f,
  0x92,
  0x9d,
  0x38,
  0xf5,
  0xbc,
  0xb6,
  0xda,
  0x21,
  0x10,
  0xff,
  0xf3,
  0xd2,
  0xcd,
  0x0c,
  0x13,
  0xec,
  0x5f,
  0x97,
  0x44,
  0x17,
  0xc4,
  0xa7,
  0x7e,
  0x3d,
  0x64,
  0x5d,
  0x19,
  0x73,
  0x60,
  0x81,
  0x4f,
  0xdc,
  0x22,
  0x2a,
  0x90,
  0x88,
  0x46,
  0xee,
  0xb8,
  0x14,
  0xde,
  0x5e,
  0x0b,
  0xdb,
  0xe0,
  0x32,
  0x3a,
  0x0a,
  0x49,
  0x06,
  0x24,
  0x5c,
  0xc2,
  0xd3,
  0xac,
  0x62,
  0x91,
  0x95,
  0xe4,
  0x79,
  0xe7,
  0xc8,
  0x37,
  0x6d,
  0x8d,
  0xd5,
  0x4e,
  0xa9,
  0x6c,
  0x56,
  0xf4,
  0xea,
  0x65,
  0x7a,
  0xae,
  0x08,
  0xba,
  0x78,
  0x25,
  0x2e,
  0x1c,
  0xa6,
  0xb4,
  0xc6,
  0xe8,
  0xdd,
  0x74,
  0x1f,
  0x4b,
  0xbd,
  0x8b,
  0x8a,
  0x70,
  0x3e,
  0xb5,
  0x66,
  0x48,
  0x03,
  0xf6,
  0x0e,
  0x61,
  0x35,
  0x57,
  0xb9,
  0x86,
  0xc1,
  0x1d,
  0x9e,
  0xe1,
  0xf8,
  0x98,
  0x11,
  0x69,
  0xd9,
  0x8e,
  0x94,
  0x9b,
  0x1e,
  0x87,
  0xe9,
  0xce,
  0x55,
  0x28,
  0xdf,
  0x8c,
  0xa1,
  0x89,
  0x0d,
  0xbf,
  0xe6,
  0x42,
  0x68,
  0x41,
  0x99,
  0x2d,
  0x0f,
  0xb0,
  0x54,
  0xbb,
  0x16,
];

/// Big-endian u64 without ByteData.setUint64 (unsupported on dart2js).
void _putU64BE(Uint8List b, int off, int v) {
  var x = v;
  for (var i = 7; i >= 0; i--) {
    b[off + i] = x % 256;
    x = x ~/ 256;
  }
}

int _xtime(int x) => ((x << 1) ^ ((x & 0x80) != 0 ? 0x1B : 0)) & 0xFF;

int _mul3(int x) => _xtime(x) ^ x;

final Uint32List _te0 = Uint32List(256);
final Uint32List _te1 = Uint32List(256);
final Uint32List _te2 = Uint32List(256);
final Uint32List _te3 = Uint32List(256);

bool _tablesReady = false;

void _initTables() {
  if (_tablesReady) return;
  for (var i = 0; i < 256; i++) {
    final s = _sbox[i];
    final s2 = _xtime(s);
    final s3 = _mul3(s);
    final v = ((s2 << 24) | (s << 16) | (s << 8) | s3) & 0xFFFFFFFF;
    _te0[i] = v;
    _te1[i] = ((v >>> 8) | (v << 24)) & 0xFFFFFFFF;
    _te2[i] = ((v >>> 16) | (v << 16)) & 0xFFFFFFFF;
    _te3[i] = ((v >>> 24) | (v << 8)) & 0xFFFFFFFF;
  }
  _tablesReady = true;
}

int _subWord(int w) =>
    (_sbox[(w >>> 24) & 0xFF] << 24) |
    (_sbox[(w >>> 16) & 0xFF] << 16) |
    (_sbox[(w >>> 8) & 0xFF] << 8) |
    _sbox[w & 0xFF];

void _aesEncryptBlock(Uint32List rk, int nr, Uint32List inp, int inOff,
    Uint32List out, int outOff) {
  var s0 = inp[inOff] ^ rk[0];
  var s1 = inp[inOff + 1] ^ rk[1];
  var s2 = inp[inOff + 2] ^ rk[2];
  var s3 = inp[inOff + 3] ^ rk[3];
  var k = 4;
  for (var r = 1; r < nr; r++) {
    final t0 = _te0[(s0 >>> 24) & 0xFF] ^
        _te1[(s1 >>> 16) & 0xFF] ^
        _te2[(s2 >>> 8) & 0xFF] ^
        _te3[s3 & 0xFF] ^
        rk[k];
    final t1 = _te0[(s1 >>> 24) & 0xFF] ^
        _te1[(s2 >>> 16) & 0xFF] ^
        _te2[(s3 >>> 8) & 0xFF] ^
        _te3[s0 & 0xFF] ^
        rk[k + 1];
    final t2 = _te0[(s2 >>> 24) & 0xFF] ^
        _te1[(s3 >>> 16) & 0xFF] ^
        _te2[(s0 >>> 8) & 0xFF] ^
        _te3[s1 & 0xFF] ^
        rk[k + 2];
    final t3 = _te0[(s3 >>> 24) & 0xFF] ^
        _te1[(s0 >>> 16) & 0xFF] ^
        _te2[(s1 >>> 8) & 0xFF] ^
        _te3[s2 & 0xFF] ^
        rk[k + 3];
    s0 = t0;
    s1 = t1;
    s2 = t2;
    s3 = t3;
    k += 4;
  }
  final kk = nr * 4;
  out[outOff] = (((_sbox[(s0 >>> 24) & 0xFF] << 24) |
              (_sbox[(s1 >>> 16) & 0xFF] << 16) |
              (_sbox[(s2 >>> 8) & 0xFF] << 8) |
              _sbox[s3 & 0xFF]) ^
          rk[kk]) &
      0xFFFFFFFF;
  out[outOff + 1] = (((_sbox[(s1 >>> 24) & 0xFF] << 24) |
              (_sbox[(s2 >>> 16) & 0xFF] << 16) |
              (_sbox[(s3 >>> 8) & 0xFF] << 8) |
              _sbox[s0 & 0xFF]) ^
          rk[kk + 1]) &
      0xFFFFFFFF;
  out[outOff + 2] = (((_sbox[(s2 >>> 24) & 0xFF] << 24) |
              (_sbox[(s3 >>> 16) & 0xFF] << 16) |
              (_sbox[(s0 >>> 8) & 0xFF] << 8) |
              _sbox[s1 & 0xFF]) ^
          rk[kk + 2]) &
      0xFFFFFFFF;
  out[outOff + 3] = (((_sbox[(s3 >>> 24) & 0xFF] << 24) |
              (_sbox[(s0 >>> 16) & 0xFF] << 16) |
              (_sbox[(s1 >>> 8) & 0xFF] << 8) |
              _sbox[s2 & 0xFF]) ^
          rk[kk + 3]) &
      0xFFFFFFFF;
}

/// AES-256-GCM with a fixed key (12-byte nonce).
class FastAesGcm {
  final Uint32List _rk;
  final int _nr;
  final Uint32List _h = Uint32List(4);
  final Uint32List _ghashTable = Uint32List(32 * 16 * 4);
  final Uint32List _z = Uint32List(4);
  final Uint8List _lenBlock = Uint8List(16);
  final Uint8List _tagScratch = Uint8List(16);

  FastAesGcm(List<int> key)
      : _rk = _expandKey(key),
        _nr = 14 {
    if (key.length != 32) {
      throw ArgumentError('FastAesGcm requires a 32-byte key');
    }
    _initTables();
    _initGhash();
  }

  static Uint32List _expandKey(List<int> key) {
    final nk = key.length ~/ 4;
    final nr = nk + 6;
    final total = 4 * (nr + 1);
    final w = Uint32List(total);
    for (var i = 0; i < nk; i++) {
      w[i] = (key[4 * i] << 24) |
          (key[4 * i + 1] << 16) |
          (key[4 * i + 2] << 8) |
          key[4 * i + 3];
    }
    var rcon = 1;
    for (var i = nk; i < total; i++) {
      var temp = w[i - 1];
      if (i % nk == 0) {
        temp = ((temp << 8) | (temp >>> 24)) & 0xFFFFFFFF;
        temp = _subWord(temp) ^ (rcon << 24);
        rcon = _xtime(rcon);
      } else if (nk > 6 && i % nk == 4) {
        temp = _subWord(temp);
      }
      w[i] = w[i - nk] ^ temp;
    }
    return w;
  }

  void _encryptBlockWords(
      Uint32List inp, int inOff, Uint32List out, int outOff) {
    _aesEncryptBlock(_rk, _nr, inp, inOff, out, outOff);
  }

  void _initGhash() {
    final zero = Uint32List(4);
    _encryptBlockWords(zero, 0, _h, 0);
    final v = Uint32List(4)..setAll(0, _h);
    final tmp = Uint32List(4);
    final t = _ghashTable;
    for (var pos = 0; pos < 32; pos++) {
      // pow[k] = H * x^(4*pos + k)
      final p0 = Uint32List(4)..setAll(0, v);
      _mulX(v);
      final p1 = Uint32List(4)..setAll(0, v);
      _mulX(v);
      final p2 = Uint32List(4)..setAll(0, v);
      _mulX(v);
      final p3 = Uint32List(4)..setAll(0, v);
      _mulX(v); // advance by x^4 for the next position
      for (var n = 0; n < 16; n++) {
        tmp[0] = 0;
        tmp[1] = 0;
        tmp[2] = 0;
        tmp[3] = 0;
        if ((n & 8) != 0) {
          tmp[0] ^= p0[0];
          tmp[1] ^= p0[1];
          tmp[2] ^= p0[2];
          tmp[3] ^= p0[3];
        }
        if ((n & 4) != 0) {
          tmp[0] ^= p1[0];
          tmp[1] ^= p1[1];
          tmp[2] ^= p1[2];
          tmp[3] ^= p1[3];
        }
        if ((n & 2) != 0) {
          tmp[0] ^= p2[0];
          tmp[1] ^= p2[1];
          tmp[2] ^= p2[2];
          tmp[3] ^= p2[3];
        }
        if ((n & 1) != 0) {
          tmp[0] ^= p3[0];
          tmp[1] ^= p3[1];
          tmp[2] ^= p3[2];
          tmp[3] ^= p3[3];
        }
        final off = (pos * 16 + n) * 4;
        t[off] = tmp[0];
        t[off + 1] = tmp[1];
        t[off + 2] = tmp[2];
        t[off + 3] = tmp[3];
      }
    }
  }

  static void _mulX(Uint32List v) {
    final lsb = v[3] & 1;
    v[3] = ((v[3] >>> 1) | ((v[2] & 1) << 31)) & 0xFFFFFFFF;
    v[2] = ((v[2] >>> 1) | ((v[1] & 1) << 31)) & 0xFFFFFFFF;
    v[1] = ((v[1] >>> 1) | ((v[0] & 1) << 31)) & 0xFFFFFFFF;
    v[0] = v[0] >>> 1;
    if (lsb != 0) v[0] ^= 0xE1000000;
  }

  void _ghashMul() {
    final z0 = _z[0], z1 = _z[1], z2 = _z[2], z3 = _z[3];
    var r0 = 0, r1 = 0, r2 = 0, r3 = 0;
    final t = _ghashTable;
    for (var pos = 0; pos < 32; pos++) {
      final word = pos < 8
          ? z0
          : pos < 16
              ? z1
              : pos < 24
                  ? z2
                  : z3;
      final nib = (word >>> (28 - 4 * (pos & 7))) & 0xF;
      final off = (pos * 16 + nib) * 4;
      r0 ^= t[off];
      r1 ^= t[off + 1];
      r2 ^= t[off + 2];
      r3 ^= t[off + 3];
    }
    _z[0] = r0 & 0xFFFFFFFF;
    _z[1] = r1 & 0xFFFFFFFF;
    _z[2] = r2 & 0xFFFFFFFF;
    _z[3] = r3 & 0xFFFFFFFF;
  }

  void _ghashUpdate(List<int> data) {
    final len = data.length;
    var i = 0;
    while (i + 16 <= len) {
      _z[0] ^= (data[i] << 24) |
          (data[i + 1] << 16) |
          (data[i + 2] << 8) |
          data[i + 3];
      _z[1] ^= (data[i + 4] << 24) |
          (data[i + 5] << 16) |
          (data[i + 6] << 8) |
          data[i + 7];
      _z[2] ^= (data[i + 8] << 24) |
          (data[i + 9] << 16) |
          (data[i + 10] << 8) |
          data[i + 11];
      _z[3] ^= (data[i + 12] << 24) |
          (data[i + 13] << 16) |
          (data[i + 14] << 8) |
          data[i + 15];
      _ghashMul();
      i += 16;
    }
    if (i < len) {
      var w0 = 0, w1 = 0, w2 = 0, w3 = 0;
      final rem = len - i;
      for (var j = 0; j < rem; j++) {
        final b = data[i + j];
        final pos = j >> 2;
        final shift = 24 - 8 * (j & 3);
        if (pos == 0) {
          w0 |= b << shift;
        } else if (pos == 1) {
          w1 |= b << shift;
        } else if (pos == 2) {
          w2 |= b << shift;
        } else {
          w3 |= b << shift;
        }
      }
      _z[0] ^= w0;
      _z[1] ^= w1;
      _z[2] ^= w2;
      _z[3] ^= w3;
      _ghashMul();
    }
  }

  Uint8List _ctrXor(List<int> input, Uint32List j0) {
    final out = Uint8List(input.length);
    _ctrXorInto(input, j0, out);
    return out;
  }

  void _ctrXorInto(List<int> input, Uint32List j0, Uint8List out) {
    final counter = Uint32List(4)..setAll(0, j0);
    // CTR starts at inc32(J0).
    var c3 = (counter[3] + 1) & 0xFFFFFFFF;
    var c2 = counter[2], c1 = counter[1], c0 = counter[0];
    if (c3 == 0) {
      c2 = (c2 + 1) & 0xFFFFFFFF;
      if (c2 == 0) {
        c1 = (c1 + 1) & 0xFFFFFFFF;
        if (c1 == 0) c0 = (c0 + 1) & 0xFFFFFFFF;
      }
    }
    final block = Uint32List(4);
    block[0] = c0;
    block[1] = c1;
    block[2] = c2;
    block[3] = c3;
    final ks = Uint32List(4);
    var i = 0;
    while (i + 16 <= input.length) {
      _encryptBlockWords(block, 0, ks, 0);
      out[i] = input[i] ^ ((ks[0] >>> 24) & 0xFF);
      out[i + 1] = input[i + 1] ^ ((ks[0] >>> 16) & 0xFF);
      out[i + 2] = input[i + 2] ^ ((ks[0] >>> 8) & 0xFF);
      out[i + 3] = input[i + 3] ^ (ks[0] & 0xFF);
      out[i + 4] = input[i + 4] ^ ((ks[1] >>> 24) & 0xFF);
      out[i + 5] = input[i + 5] ^ ((ks[1] >>> 16) & 0xFF);
      out[i + 6] = input[i + 6] ^ ((ks[1] >>> 8) & 0xFF);
      out[i + 7] = input[i + 7] ^ (ks[1] & 0xFF);
      out[i + 8] = input[i + 8] ^ ((ks[2] >>> 24) & 0xFF);
      out[i + 9] = input[i + 9] ^ ((ks[2] >>> 16) & 0xFF);
      out[i + 10] = input[i + 10] ^ ((ks[2] >>> 8) & 0xFF);
      out[i + 11] = input[i + 11] ^ (ks[2] & 0xFF);
      out[i + 12] = input[i + 12] ^ ((ks[3] >>> 24) & 0xFF);
      out[i + 13] = input[i + 13] ^ ((ks[3] >>> 16) & 0xFF);
      out[i + 14] = input[i + 14] ^ ((ks[3] >>> 8) & 0xFF);
      out[i + 15] = input[i + 15] ^ (ks[3] & 0xFF);
      // inc32
      block[3] = (block[3] + 1) & 0xFFFFFFFF;
      if (block[3] == 0) {
        block[2] = (block[2] + 1) & 0xFFFFFFFF;
        if (block[2] == 0) {
          block[1] = (block[1] + 1) & 0xFFFFFFFF;
          if (block[1] == 0) block[0] = (block[0] + 1) & 0xFFFFFFFF;
        }
      }
      i += 16;
    }
    if (i < input.length) {
      _encryptBlockWords(block, 0, ks, 0);
      final rem = input.length - i;
      for (var j = 0; j < rem; j++) {
        final word = ks[j >> 2];
        final shift = 24 - 8 * (j & 3);
        out[i + j] = input[i + j] ^ ((word >>> shift) & 0xFF);
      }
    }
  }

  Uint32List _j0(List<int> nonce) {
    if (nonce.length != 12) {
      throw ArgumentError('FastAesGcm requires a 12-byte nonce');
    }
    final j = Uint32List(4);
    j[0] = (nonce[0] << 24) | (nonce[1] << 16) | (nonce[2] << 8) | nonce[3];
    j[1] = (nonce[4] << 24) | (nonce[5] << 16) | (nonce[6] << 8) | nonce[7];
    j[2] = (nonce[8] << 24) | (nonce[9] << 16) | (nonce[10] << 8) | nonce[11];
    j[3] = 1;
    return j;
  }

  void _computeTagInto(
      List<int> ct, List<int> aad, Uint32List j0, Uint8List tag) {
    _z[0] = 0;
    _z[1] = 0;
    _z[2] = 0;
    _z[3] = 0;
    _ghashUpdate(aad);
    _ghashUpdate(ct);
    final lenBlock = _lenBlock;
    _putU64BE(lenBlock, 0, aad.length * 8);
    _putU64BE(lenBlock, 8, ct.length * 8);
    _ghashUpdate(lenBlock);
    final ej0 = Uint32List(4);
    _encryptBlockWords(j0, 0, ej0, 0);
    final td = ByteData.view(tag.buffer);
    td.setUint32(0, (_z[0] ^ ej0[0]) & 0xFFFFFFFF);
    td.setUint32(4, (_z[1] ^ ej0[1]) & 0xFFFFFFFF);
    td.setUint32(8, (_z[2] ^ ej0[2]) & 0xFFFFFFFF);
    td.setUint32(12, (_z[3] ^ ej0[3]) & 0xFFFFFFFF);
  }

  /// Encrypt into caller-provided buffers (length >= plain.length / 16).
  void encryptInto(
    List<int> plain,
    List<int> nonce,
    List<int> aad,
    Uint8List outCt,
    Uint8List outTag,
  ) {
    final j0 = _j0(nonce);
    _ctrXorInto(plain, j0, outCt);
    _computeTagInto(
        plain.length == outCt.length
            ? outCt
            : Uint8List.sublistView(outCt, 0, plain.length),
        aad,
        j0,
        outTag);
  }

  ({Uint8List ct, Uint8List tag}) encrypt(
    List<int> plain,
    List<int> nonce,
    List<int> aad,
  ) {
    final ct = Uint8List(plain.length);
    final tag = Uint8List(16);
    encryptInto(plain, nonce, aad, ct, tag);
    return (ct: ct, tag: tag);
  }

  /// Verify then decrypt into caller-provided [out] (length >= ct.length).
  void decryptInto(
    List<int> ct,
    List<int> tag,
    List<int> nonce,
    List<int> aad,
    Uint8List out,
  ) {
    final j0 = _j0(nonce);
    final expected = _tagScratch;
    _computeTagInto(ct, aad, j0, expected);
    var diff = 0;
    for (var i = 0; i < 16; i++) {
      diff |= expected[i] ^ (i < tag.length ? tag[i] : 0);
    }
    if (tag.length != 16 || diff != 0) {
      throw const GcmAuthError();
    }
    _ctrXorInto(ct, j0, out);
  }

  Uint8List decrypt(
    List<int> ct,
    List<int> tag,
    List<int> nonce,
    List<int> aad,
  ) {
    final out = Uint8List(ct.length);
    decryptInto(ct, tag, nonce, aad, out);
    return out;
  }
}

/// AES-256-CTR keystream generator (no authentication; never used for
/// encryption of user data). v3.0.1 (AF-01): the V5 filler body is generated
/// from this keystream, seeded with 256 bits from the OS CSPRNG, so it is
/// indistinguishable from ciphertext at bulk speed. Pinned by the NIST
/// SP 800-38A AES-256-CTR vector in test/fast_gcm_test.dart.
class FastAesCtr {
  final Uint32List _rk;
  final Uint32List _ctr = Uint32List(4);
  final Uint32List _ks = Uint32List(4);
  int _ksPos = 16;

  FastAesCtr(List<int> key, List<int> initialCounter)
      : _rk = FastAesGcm._expandKey(key) {
    if (key.length != 32) {
      throw ArgumentError('FastAesCtr requires a 32-byte key');
    }
    if (initialCounter.length != 16) {
      throw ArgumentError('FastAesCtr requires a 16-byte counter block');
    }
    _initTables();
    for (var i = 0; i < 4; i++) {
      _ctr[i] = ((initialCounter[4 * i] << 24) |
              (initialCounter[4 * i + 1] << 16) |
              (initialCounter[4 * i + 2] << 8) |
              initialCounter[4 * i + 3]) &
          0xFFFFFFFF;
    }
  }

  void _nextBlock() {
    _aesEncryptBlock(_rk, 14, _ctr, 0, _ks, 0);
    for (var i = 3; i >= 0; i--) {
      final v = (_ctr[i] + 1) & 0xFFFFFFFF;
      _ctr[i] = v;
      if (v != 0) break;
    }
    _ksPos = 0;
  }

  /// Fill the first [len] bytes of [out] with keystream.
  void keystream(Uint8List out, int len) {
    var pos = 0;
    while (pos < len) {
      if (_ksPos >= 16) _nextBlock();
      if ((_ksPos & 3) == 0 && pos + 4 <= len) {
        final v = _ks[_ksPos >> 2];
        out[pos] = (v >>> 24) & 0xFF;
        out[pos + 1] = (v >>> 16) & 0xFF;
        out[pos + 2] = (v >>> 8) & 0xFF;
        out[pos + 3] = v & 0xFF;
        _ksPos += 4;
        pos += 4;
      } else {
        out[pos++] = (_ks[_ksPos >> 2] >>> (24 - 8 * (_ksPos & 3))) & 0xFF;
        _ksPos++;
      }
    }
  }
}
