import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart' as c;
import 'package:flutter_test/flutter_test.dart';
import 'package:vctcrypt/crypto/fast_gcm.dart';

Uint8List _hex(String s) {
  final clean = s.replaceAll(RegExp(r'\s+'), '');
  final out = Uint8List(clean.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

String _toHex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('FastAesGcm NIST AES-256-GCM vectors', () {
    final key = Uint8List(32);
    final nonce = Uint8List(12);
    final g = FastAesGcm(key);
    final r0 = g.encrypt(const [], nonce, const []);
    expect(r0.ct, isEmpty);
    expect(_toHex(r0.tag), '530f8afbc74536b9a963b4f1c4cb738b');

    final r1 = g.encrypt(Uint8List(16), nonce, const []);
    expect(_toHex(r1.ct), 'cea7403d4d606b6e074ec5d3baf39d18');
    expect(_toHex(r1.tag), 'd0d1c8a799996bf0265b98b5d48ab919');

    final key2 = _hex(
        'feffe9928665731c6d6a8f9467308308feffe9928665731c6d6a8f9467308308');
    final iv2 = _hex('cafebabefacedbaddecaf888');
    final pt = _hex(
        'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a72'
        '1c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b391aafd255');
    final aad = _hex('feedfacedeadbeeffeedfacedeadbeefabaddad2');
    final g2 = FastAesGcm(key2);
    final r2 = g2.encrypt(pt, iv2, aad);
    expect(
        _toHex(r2.ct),
        '522dc1f099567d07f47f37a32a84427d643a8cdcbfe5c0c97598a2bd2555d1aa'
        '8cb08e48590dbb3da7b08b1056828838c5f61e6393ba7a0abcc9f662898015ad');
    // Cross-checked against package:cryptography (same ciphertext above).
    expect(_toHex(r2.tag), '2df7cd675b4f09163b41ebf980a7f638');

    final back = g2.decrypt(r2.ct, r2.tag, iv2, aad);
    expect(back, pt);

    // Tamper detection.
    final badTag = Uint8List.fromList(r2.tag)..[0] ^= 1;
    expect(() => g2.decrypt(r2.ct, badTag, iv2, aad), throwsA(isA<GcmAuthError>()));
    final badCt = Uint8List.fromList(r2.ct)..[5] ^= 1;
    expect(() => g2.decrypt(badCt, r2.tag, iv2, aad), throwsA(isA<GcmAuthError>()));
  });

  test('FastAesGcm cross-checks cryptography package', () async {
    final rng = Random(42);
    final gcm = c.AesGcm.with256bits();
    for (var t = 0; t < 40; t++) {
      final key = Uint8List.fromList(List.generate(32, (_) => rng.nextInt(256)));
      final nonce = Uint8List.fromList(List.generate(12, (_) => rng.nextInt(256)));
      final aad = Uint8List.fromList(
          List.generate(rng.nextInt(80), (_) => rng.nextInt(256)));
      final pt = Uint8List.fromList(
          List.generate(rng.nextInt(200), (_) => rng.nextInt(256)));

      final fast = FastAesGcm(key);
      final r = fast.encrypt(pt, nonce, aad);

      final ref = await gcm.encrypt(pt,
          secretKey: c.SecretKey(key), nonce: nonce, aad: aad);
      expect(_toHex(r.ct), _toHex(ref.cipherText), reason: 'ct case $t');
      expect(_toHex(r.tag), _toHex(ref.mac.bytes), reason: 'tag case $t');

      final plain = fast.decrypt(r.ct, r.tag, nonce, aad);
      expect(_toHex(plain), _toHex(pt), reason: 'decrypt case $t');

      final refDec = await gcm.decrypt(
          c.SecretBox(r.ct, nonce: nonce, mac: c.Mac(r.tag)),
          secretKey: c.SecretKey(key),
          aad: aad);
      expect(_toHex(refDec), _toHex(pt), reason: 'ref decrypt case $t');
    }
  });

  test('FastAesGcm throughput', () {
    final key = Uint8List.fromList(List.filled(32, 1));
    final nonce = Uint8List.fromList(List.filled(12, 2));
    final g = FastAesGcm(key);
    final data = Uint8List(1 << 20);
    // Warm up tables.
    g.encrypt(Uint8List(16), nonce, const []);
    final sw = Stopwatch()..start();
    for (var i = 0; i < 20; i++) {
      final r = g.encrypt(data, nonce, const []);
      expect(r.ct.length, data.length);
    }
    final ms = sw.elapsedMilliseconds;
    // ignore: avoid_print
    print('FastAesGcm encrypt 20 MB: $ms ms (${(20000 / ms).toStringAsFixed(1)} MB/s)');
    expect(ms, lessThan(20000));
  });
}
