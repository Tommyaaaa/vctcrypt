/// VCTCrypt - core engine test suite (v1.6.0)
///
/// Groups:
///   1. ML-KEM-768 Known Answer Tests - fixed vectors generated with
///      Go's crypto/mlkem (see tool/mlkem_interop.dart). Failures here
///      mean the vendored implementation no longer matches the FIPS 203
///      reference behaviour.
///   2. Key containers (.vctpub / .vctkey) roundtrip + failure paths.
///   3. V1 password format roundtrip (CLI compatibility).
///   4. V3 hybrid envelope: dual-channel, key-only, wrong-key and
///      wrong-channel errors.
///
/// Note: every password-channel operation burns a 600K-iteration
/// PBKDF2 (that is the product's design), so this suite takes ~30-60s.

import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:vctcrypt/crypto/vendor/mlkem/mlkem.dart';

import 'package:vctcrypt/crypto/vct_crypto.dart' as crypto;
import 'package:vctcrypt/crypto/vct_keys.dart' as keys;
import 'package:vctcrypt/crypto/vct_names.dart' as names;
import 'package:vctcrypt/i18n/strings.dart';
import 'package:vctcrypt/utils/launch_intent.dart' as launch;
import 'package:vctcrypt/widgets/password_strength.dart';

const _katAsset = 'test/mlkem768_kat.json';

Uint8List _unhex(String s) => Uint8List.fromList([
      for (var i = 0; i < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16),
    ]);

late Directory _tmp;
File _tmpFile(String name, List<int> bytes) {
  final f = File('${_tmp.path}/$name');
  f.writeAsBytesSync(bytes, flush: true);
  return f;
}

/// v3.0.0: these legacy tests exercise the V4 container; inject the
/// legacyV4 flag so they keep covering the old format while the default
/// path moves to V5 (covered by test/v5_test.dart).
Future<crypto.EncryptResult> _encryptV4(
  String filePath,
  String password,
  crypto.ProgressCallback? onProgress, {
  crypto.EncryptOptions? options,
  String? outputPath,
}) {
  final o = options;
  return crypto.encryptFile(
    filePath,
    password,
    onProgress,
    outputPath: outputPath,
    options: crypto.EncryptOptions(
      decoyPassword: o?.decoyPassword,
      decoyFilePath: o?.decoyFilePath,
      duressPassword: o?.duressPassword,
      shredOriginal: o?.shredOriginal ?? false,
      legacyV4: true,
    ),
  );
}

List<int> _rand(int n) {
  final r = Random.secure();
  return List<int>.generate(n, (_) => r.nextInt(256));
}

/// v2.5.0 (M4): build a genuine legacy V1 file (12-byte magic) or the
/// 11-byte buggy variant, using the exact derivation the 1.x releases
/// used. This is a fixture generator only - production code never writes
/// V1 any more, so it is the only way to prove old files still open.
Future<Uint8List> _buildLegacyV1({
  required String name,
  required List<int> data,
  required String password,
  bool oldMagic = false,
}) async {
  const saltLen = 48, nonceLen = 12;
  final salt = _rand(saltLen);
  final n1 = _rand(nonceLen);
  final n2 = _rand(nonceLen);
  final n3 = _rand(nonceLen);

  Future<List<int>> pb(String label) async {
    final p =
        Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 600000, bits: 256);
    final k = await p.deriveKey(
        secretKey: SecretKey(utf8.encode('$password::$label')), nonce: salt);
    return k.extractBytes();
  }

  final vk = await pb('V');
  final k1 = await pb('1');
  final k2 = await pb('2');
  final k3 = await pb('3');

  Future<({List<int> ct, List<int> tag})> enc(
      List<int> key, List<int> nonce, List<int> pt) async {
    final box = await AesGcm.with256bits()
        .encrypt(pt, secretKey: SecretKey(key), nonce: nonce);
    return (ct: box.cipherText, tag: box.mac.bytes);
  }

  final nameBytes = utf8.encode(name);
  final payload = <int>[
    nameBytes.length & 0xFF,
    (nameBytes.length >> 8) & 0xFF,
    ...nameBytes,
    ...data,
  ];

  final l1 = await enc(k1, n1, payload);
  final l2 = await enc(k2, n2, [...l1.tag, ...l1.ct]);
  final l3 = await enc(k3, n3, [...l2.tag, ...l2.ct]);

  final hmac = await Hmac.sha256()
      .calculateMac([...salt, ...n1, ...n2, ...n3], secretKey: SecretKey(vk));

  final magic = oldMagic
      ? utf8.encode('VCTCRYPT1\x00\x00')
      : utf8.encode('VCTCRYPT1\x00\x00\x00');

  return Uint8List.fromList([
    ...magic,
    ...salt,
    ...n1,
    ...n2,
    ...n3,
    ...hmac.bytes,
    ...l3.ct,
    ...l3.tag,
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Path provider is never used by these code paths; stub the channel
  // anyway so any accidental use fails loudly instead of hanging.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async =>
              throw StateError('path_provider must not be used here'));

  setUpAll(() {
    _tmp = Directory.systemTemp.createTempSync('vctcrypt_test');
  });
  tearDownAll(() {
    _tmp.deleteSync(recursive: true);
  });

  // ============================================================
  // 1. ML-KEM-768 KAT (Go crypto/mlkem reference vectors)
  // ============================================================
  group('ML-KEM-768 KAT (Go cross-validation)', () {
    final kat = (jsonDecode(File(_katAsset).readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();

    test('fixture has vectors', () {
      expect(kat, isNotEmpty);
      for (final v in kat) {
        expect(_unhex(v['ek'] as String).length, 1184);
        expect(_unhex(v['dk'] as String).length, 2400);
        expect(_unhex(v['ct'] as String).length, 1088);
        expect(_unhex(v['ss'] as String).length, 32);
      }
    });

    for (var i = 0; i < kat.length; i++) {
      test('vector $i: encapsulate matches', () {
        final kem = PqcKem.kyber768;
        final ek = _unhex(kat[i]['ek'] as String);
        final m = _unhex(kat[i]['m'] as String);
        final ct = _unhex(kat[i]['ct'] as String);
        final ss = _unhex(kat[i]['ss'] as String);

        final (outCt, outSs) = kem.encapsulateDeterministic(ek, m);
        expect(outCt, equals(ct));
        expect(outSs, equals(ss));
      });

      test('vector $i: decapsulate matches', () {
        final kem = PqcKem.kyber768;
        final dk = _unhex(kat[i]['dk'] as String);
        final ct = _unhex(kat[i]['ct'] as String);
        final ss = _unhex(kat[i]['ss'] as String);

        expect(kem.decapsulate(dk, ct), equals(ss));
      });
    }

    test('implicit rejection: tampered ciphertext yields a different key', () {
      final kem = PqcKem.kyber768;
      final dk = _unhex(kat[0]['dk'] as String);
      final ct = _unhex(kat[0]['ct'] as String);
      final ss = _unhex(kat[0]['ss'] as String);

      final bad = Uint8List.fromList(ct)..[0] ^= 0x01;
      final ssBad = kem.decapsulate(dk, bad);
      expect(ssBad, isNot(equals(ss)));
      expect(ssBad.length, 32);
    });

    test('invalid public key length is rejected', () {
      final kem = PqcKem.kyber768;
      expect(() => kem.encapsulate(Uint8List(1183)),
          throwsA(isA<ArgumentError>()));
    });
  });

  // ============================================================
  // 2. Key containers
  // ============================================================
  group('key containers', () {
    test('.vctpub serialize/parse roundtrip + fingerprint', () {
      final (pub, _) = keys.generateKeyPair('Laptop');
      final bytes = pub.serialize();
      final parsed = keys.VctPublicKey.parse(bytes);

      expect(parsed.name, 'Laptop');
      expect(parsed.ek, equals(pub.ek));
      expect(parsed.fingerprint, pub.fingerprint);
      expect(parsed.fingerprint, hasLength(16));
      expect(keys.sniffKeyType(bytes), keys.keyTypePublic);
    });

    test('.vctkey wrap/unwrap roundtrip embeds the public key', () async {
      final (pub, priv) = keys.generateKeyPair('Tommy');
      final wrapped = await priv.serializeWrapped('hunter22');
      expect(keys.sniffKeyType(wrapped), keys.keyTypePrivate);

      final unwrapped =
          await keys.VctPrivateKey.parseWrapped(wrapped, 'hunter22');
      expect(unwrapped.name, 'Tommy');
      expect(unwrapped.dk, equals(priv.dk));
      expect(unwrapped.publicKey.ek, equals(pub.ek));
      expect(unwrapped.publicKey.name, 'Tommy');
    });

    test('wrong wrap password -> WRONG_KEY_PASSWORD', () async {
      final (_, priv) = keys.generateKeyPair('x');
      final wrapped = await priv.serializeWrapped('correct horse');
      expect(
        () => keys.VctPrivateKey.parseWrapped(wrapped, 'wrong battery'),
        throwsA(isA<keys.KeyFileException>()
            .having((e) => e.code, 'code', keys.errWrongKeyPassword)),
      );
    });

    test('corrupted / non-key file -> BAD_KEY_FILE', () {
      expect(
        () => keys.VctPublicKey.parse(Uint8List.fromList(List.filled(1200, 7))),
        throwsA(isA<keys.KeyFileException>()
            .having((e) => e.code, 'code', keys.errBadKeyFile)),
      );
      expect(
        () => keys.sniffKeyType(Uint8List(10)),
        throwsA(isA<keys.KeyFileException>()),
      );
    });

    test('.vctpub container is not accepted as a private key', () async {
      final (pub, _) = keys.generateKeyPair('y');
      final bytes = pub.serialize();
      expect(
        () async => keys.VctPrivateKey.parseWrapped(bytes, 'whatever'),
        throwsA(isA<keys.KeyFileException>()),
      );
    });
  });

  // ============================================================
  // 3. Password format: current release writes V4 (v2.5.0), older
  //    V1/V2/V3 files must still open.
  // ============================================================
  group('password format (V4 current)', () {
    test('encrypt/decrypt roundtrip', () async {
      final src =
          _tmpFile('hello.txt', utf8.encode('hello VCTCrypt v1 roundtrip'));
      final enc = await _encryptV4(src.path, 'pass1234', null);
      expect(enc.success, isTrue);
      expect(enc.usedKem, isFalse);
      expect(enc.outputPath, endsWith('.VCT'));

      final dec = await crypto.decryptFile(enc.outputPath!, 'pass1234', null);
      expect(dec.success, isTrue);
      expect(dec.originalName, 'hello.txt');
      expect(File(dec.outputPath!).readAsBytesSync(),
          equals(utf8.encode('hello VCTCrypt v1 roundtrip')));

      expect(crypto.detectFormat(File(enc.outputPath!).readAsBytesSync()),
          crypto.fmtV4);
    });

    test('wrong password -> WRONG_PASSWORD', () async {
      final src = _tmpFile('secret.bin', List.generate(1024, (i) => i & 0xFF));
      final enc = await _encryptV4(src.path, 'right-pass', null);
      final dec = await crypto.decryptFile(enc.outputPath!, 'wrong-pass', null);
      expect(dec.success, isFalse);
      expect(dec.error, 'WRONG_PASSWORD');
    });

    test('legacy V1 file (12-byte magic) still opens', () async {
      final fixture = await _buildLegacyV1(
        name: 'legacy.txt',
        data: utf8.encode('written by VCTCrypt 1.x'),
        password: 'old-pass',
      );
      final f = _tmpFile('legacy_v1.VCT', fixture);
      expect(crypto.detectFormat(fixture), crypto.fmtV1);

      final dec = await crypto.decryptFile(f.path, 'old-pass', null);
      expect(dec.success, isTrue, reason: dec.error ?? '');
      expect(dec.originalName, 'legacy.txt');
      expect(File(dec.outputPath!).readAsBytesSync(),
          equals(utf8.encode('written by VCTCrypt 1.x')));
    });

    test('legacy buggy V1 file (11-byte magic) still opens', () async {
      final fixture = await _buildLegacyV1(
        name: 'buggy.txt',
        data: utf8.encode('old flutter build'),
        password: 'old-pass',
        oldMagic: true,
      );
      final f = _tmpFile('legacy_v1old.VCT', fixture);
      expect(crypto.detectFormat(fixture), crypto.fmtV1Old);

      final dec = await crypto.decryptFile(f.path, 'old-pass', null);
      expect(dec.success, isTrue, reason: dec.error ?? '');
      expect(File(dec.outputPath!).readAsBytesSync(),
          equals(utf8.encode('old flutter build')));
    });
  });

  // ============================================================
  // 4. V3 hybrid envelope (ML-KEM-768)
  // ============================================================
  group('V3 hybrid envelope', () {
    test('dual channel: password AND private key both open the file', () async {
      final payload =
          List.generate(4096, (i) => (i * 31) & 0xFF); // 4 KiB binary
      final src = _tmpFile('photo.bin', payload);
      final (pub, priv) = keys.generateKeyPair('Tester');

      final enc = await crypto.encryptFileHybrid(
        src.path,
        crypto.HybridEncryptOptions(password: 'dual-pass', recipient: pub),
        null,
      );
      expect(enc.success, isTrue, reason: enc.error ?? '');
      expect(enc.usedKem, isTrue);

      final v3Bytes = File(enc.outputPath!).readAsBytesSync();
      expect(crypto.detectFormat(v3Bytes), crypto.fmtV3);

      // Channel A: the password opens it.
      final decPw =
          await crypto.decryptFile(enc.outputPath!, 'dual-pass', null);
      expect(decPw.success, isTrue, reason: decPw.error ?? '');
      expect(decPw.originalName, 'photo.bin');
      expect(File(decPw.outputPath!).readAsBytesSync(), equals(payload));

      // Channel B: the private key opens it too.
      final decKey =
          await crypto.decryptFileWithKey(enc.outputPath!, priv, null);
      expect(decKey.success, isTrue, reason: decKey.error ?? '');
      expect(File(decKey.outputPath!).readAsBytesSync(), equals(payload));
    });

    test('key-only: password path reports KEY_REQUIRED, key path works',
        () async {
      final src =
          _tmpFile('keys_only.dat', utf8.encode('post-quantum payload'));
      final (pub, priv) = keys.generateKeyPair('KeyOnly');

      final enc = await crypto.encryptFileHybrid(
        src.path,
        crypto.HybridEncryptOptions(recipient: pub), // no password
        null,
      );
      expect(enc.success, isTrue, reason: enc.error ?? '');
      expect(enc.usedKem, isTrue);

      // v2.7.5 (X-01): the password path no longer reads the channel flags,
      // so an absent password channel is reported as a wrong password
      // (uniform, non-revealing) instead of KEY_REQUIRED.
      final decPw = await crypto.decryptFile(enc.outputPath!, 'anything', null);
      expect(decPw.success, isFalse);
      expect(decPw.error, 'WRONG_PASSWORD');

      // The private key works.
      final decKey =
          await crypto.decryptFileWithKey(enc.outputPath!, priv, null);
      expect(decKey.success, isTrue, reason: decKey.error ?? '');
      expect(File(decKey.outputPath!).readAsBytesSync(),
          equals(utf8.encode('post-quantum payload')));
    });

    test('wrong key -> KEY_NOT_APPLICABLE', () async {
      final src = _tmpFile('wrongkey.txt', utf8.encode('not for you'));
      final (pub, _) = keys.generateKeyPair('Right');
      final (_, wrongPriv) = keys.generateKeyPair('Wrong');

      final enc = await crypto.encryptFileHybrid(
        src.path,
        crypto.HybridEncryptOptions(recipient: pub),
        null,
      );
      expect(enc.success, isTrue);

      final dec =
          await crypto.decryptFileWithKey(enc.outputPath!, wrongPriv, null);
      expect(dec.success, isFalse);
      // v2.7.5 (X-01): flags are ignored; a non-matching KEM wrap is
      // simply "not for this key", the same as a file without a KEM slot.
      expect(dec.error, 'KEY_NOT_APPLICABLE');
    });

    test('private key cannot open a V1 password file -> KEY_NOT_APPLICABLE',
        () async {
      final src = _tmpFile('legacy.txt', utf8.encode('legacy data'));
      final (_, priv) = keys.generateKeyPair('L');

      final enc = await _encryptV4(src.path, 'legacy-pass', null);
      expect(enc.success, isTrue);

      final dec = await crypto.decryptFileWithKey(enc.outputPath!, priv, null);
      expect(dec.success, isFalse);
      expect(dec.error, 'KEY_NOT_APPLICABLE');
    });

    test('no password and no recipient -> NO_UNLOCK_CHANNEL', () async {
      final src = _tmpFile('empty_channels.txt', utf8.encode('x'));
      final enc = await crypto.encryptFileHybrid(
        src.path,
        const crypto.HybridEncryptOptions(),
        null,
      );
      expect(enc.success, isFalse);
      expect(enc.error, 'NO_UNLOCK_CHANNEL');
    });

    test('wrapped .vctkey from disk unlocks a key-only file end-to-end',
        () async {
      final src = _tmpFile('e2e.bin', utf8.encode('end to end'));
      final (pub, priv) = keys.generateKeyPair('E2E');

      // Encrypt to the recipient...
      final enc = await crypto.encryptFileHybrid(
        src.path,
        crypto.HybridEncryptOptions(recipient: pub),
        null,
      );
      expect(enc.success, isTrue);

      // ...store the private key as a password-wrapped container...
      final container = await priv.serializeWrapped('key-pw-99');
      final keyFile = _tmpFile('E2E.vctkey', container);

      // ...and reopen it the way the Decrypt screen does.
      final loaded = await keys.VctPrivateKey.parseWrapped(
          keyFile.readAsBytesSync(), 'key-pw-99');
      final dec =
          await crypto.decryptFileWithKey(enc.outputPath!, loaded, null);
      expect(dec.success, isTrue, reason: dec.error ?? '');
      expect(File(dec.outputPath!).readAsBytesSync(),
          equals(utf8.encode('end to end')));
    });
  });

  // ============================================================
  // 5. H1 - output path sanitization (Zip Slip, v2.4.0)
  // ============================================================
  group('H1 - output path sanitization', () {
    test('rejects path traversal and platform tricks', () {
      for (final raw in [
        '../evil.sh',
        '../../.bashrc',
        '../../.config/autostart/evil.desktop',
        '../etc/./passwd',
        '/etc/cron.d/evil',
        r'..\..\evil.exe', // Windows separators
        r'C:\Windows\Temp\evil.exe',
        '会议纪要.pdf/../../../.bashrc',
        'safe.txt\x00../evil',
        '${'a' * 600}/../evil',
      ]) {
        final safe = crypto.sanitizeFileName(raw);
        expect(safe.contains('/'), isFalse, reason: '$raw -> $safe');
        expect(safe.contains(r'\'), isFalse, reason: '$raw -> $safe');
        expect(safe.contains('..'), isFalse, reason: '$raw -> $safe');
        expect(safe, isNotEmpty);
      }
    });

    test('preserves normal file names', () {
      expect(crypto.sanitizeFileName('report.pdf'), 'report.pdf');
      expect(crypto.sanitizeFileName('季度财报.xlsx'), '季度财报.xlsx');
      expect(crypto.sanitizeFileName('a.b.c.tar.gz'), 'a.b.c.tar.gz');
      expect(crypto.sanitizeFileName('my file (1).txt'), 'my file (1).txt');
    });

    test('handles degenerate input', () {
      for (final raw in [
        '',
        '/',
        '.',
        '..',
        '   ',
        'evil.exe. ',
        'CON',
        'nul.txt',
      ]) {
        final safe = crypto.sanitizeFileName(raw);
        expect(safe, isNotEmpty, reason: raw);
        expect(safe.contains('/'), isFalse, reason: raw);
      }
    });

    test('decrypted output never escapes the input directory', () async {
      final src = _tmpFile('inside.txt', utf8.encode('contained payload'));
      final enc = await _encryptV4(src.path, 'pass1234', null);
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final dec = await crypto.decryptFile(enc.outputPath!, 'pass1234', null);
      expect(dec.success, isTrue, reason: dec.error ?? '');
      expect(dec.originalName, 'inside.txt');
      expect(dec.outputPath, isNotNull);
      expect(File(dec.outputPath!).parent.path, equals(_tmp.path));
    });
  });

  // ============================================================
  // 6. H2 - filler length must not betray whether a decoy is set
  // ============================================================
  group('H2 - filler length indistinguishable', () {
    // v2.5.0: V4 layout - magic 12 + ver 1 + flags 1 + realCtLen 8,
    // then the three slots; total header 334 bytes.
    const headerLen = 334;
    const tagLen = 16;
    const realCtLenOff = 14;

    int decoyAreaLen(Uint8List blob) {
      final realCtLen =
          ByteData.sublistView(blob, realCtLenOff, realCtLenOff + 8)
              .getUint64(0, Endian.little);
      return blob.length - headerLen - realCtLen - tagLen * 2;
    }

    test('filler scales with the real partition', () async {
      for (final size in [50 * 1024, 400 * 1024]) {
        final src =
            _tmpFile('f$size.bin', List.generate(size, (i) => i & 0xFF));
        final enc = await _encryptV4(src.path, 'pw123456', null);
        expect(enc.success, isTrue, reason: enc.error ?? '');

        final blob = File(enc.outputPath!).readAsBytesSync();
        final realCtLen =
            ByteData.sublistView(blob, realCtLenOff, realCtLenOff + 8)
                .getUint64(0, Endian.little);
        final decoyLen = decoyAreaLen(blob);

        // The hole that made "a decoy exists" inferable: a fixed 240..2039
        // byte filler next to a much larger real partition.
        expect(decoyLen, greaterThan(240));
        expect(decoyLen, greaterThan((realCtLen * 0.75).round()),
            reason: 'filler must be comparable to realCtLen=$realCtLen');
        expect(decoyLen, lessThan((realCtLen * 1.25).round()),
            reason: 'filler must be comparable to realCtLen=$realCtLen');
      }
    });
  });

  // ============================================================
  // 7. M4 - decoy and duress end-to-end roundtrips
  // ============================================================
  group('M4 - decoy / duress roundtrip', () {
    test('decoy password reveals the decoy file, not the real one', () async {
      final real = _tmpFile('real.txt', utf8.encode('REAL SECRET'));
      final cover = _tmpFile('cover.txt', utf8.encode('harmless cover data'));

      final enc = await _encryptV4(real.path, 'real-pass', null,
          options: crypto.EncryptOptions(
            decoyPassword: 'decoy-pass',
            decoyFilePath: cover.path,
          ));
      expect(enc.success, isTrue, reason: enc.error ?? '');
      expect(enc.usedDecoy, isTrue);

      final realDec =
          await crypto.decryptFile(enc.outputPath!, 'real-pass', null);
      expect(realDec.success, isTrue, reason: realDec.error ?? '');
      expect(realDec.isDecoy, isFalse);
      expect(File(realDec.outputPath!).readAsBytesSync(),
          equals(utf8.encode('REAL SECRET')));

      final decDec =
          await crypto.decryptFile(enc.outputPath!, 'decoy-pass', null);
      expect(decDec.success, isTrue, reason: decDec.error ?? '');
      expect(decDec.isDecoy, isTrue);
      expect(decDec.originalName, 'cover.txt');
      expect(File(decDec.outputPath!).readAsBytesSync(),
          equals(utf8.encode('harmless cover data')));
    });

    test('duress password shreds the file and looks like a wrong password',
        () async {
      final real = _tmpFile('coercion.txt', utf8.encode('must stay hidden'));
      final enc = await _encryptV4(real.path, 'real-pass', null,
          options: const crypto.EncryptOptions(duressPassword: 'duress-pass'));
      expect(enc.success, isTrue, reason: enc.error ?? '');
      expect(enc.usedDuress, isTrue);

      final dec =
          await crypto.decryptFile(enc.outputPath!, 'duress-pass', null);
      // Indistinguishable from a wrong password, but the file is gone.
      expect(dec.success, isFalse);
      expect(dec.error, 'WRONG_PASSWORD');
      expect(dec.duressTriggered, isTrue);
      expect(File(enc.outputPath!).existsSync(), isFalse);

      // Even the correct password cannot reopen a destroyed file.
      final again =
          await crypto.decryptFile(enc.outputPath!, 'real-pass', null);
      expect(again.success, isFalse);
    });

    test('a plain wrong password does NOT destroy the file', () async {
      final real = _tmpFile('safe.txt', utf8.encode('keep me'));
      final enc = await _encryptV4(real.path, 'real-pass', null,
          options: const crypto.EncryptOptions(duressPassword: 'duress-pass'));
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final dec = await crypto.decryptFile(enc.outputPath!, 'nope-nope', null);
      expect(dec.success, isFalse);
      expect(dec.duressTriggered, isFalse);
      expect(File(enc.outputPath!).existsSync(), isTrue);
    });
  });

  // ============================================================
  // 8. H5 - the V4 header is authenticated as GCM AAD
  // ============================================================
  group('H5 - authenticated V4 header', () {
    test('flipping the stored ciphertext length is detected', () async {
      final src =
          _tmpFile('tamper_len.bin', List.generate(2048, (i) => i & 0xFF));
      final enc = await _encryptV4(src.path, 'pw-tamper', null);
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final blob = File(enc.outputPath!).readAsBytesSync();
      blob[14] ^= 0x01; // REAL_CT_LEN low byte
      final broken = _tmpFile('tamper_len_broken.VCT', blob);

      final dec = await crypto.decryptFile(broken.path, 'pw-tamper', null);
      expect(dec.success, isFalse);
    });

    test('flipping a salt byte is detected', () async {
      final src = _tmpFile('tamper_salt.bin', utf8.encode('salt-bound'));
      final enc = await _encryptV4(src.path, 'pw-tamper', null);
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final blob = File(enc.outputPath!).readAsBytesSync();
      blob[22] ^= 0x01; // first byte of the real salt
      final broken = _tmpFile('tamper_salt_broken.VCT', blob);

      final dec = await crypto.decryptFile(broken.path, 'pw-tamper', null);
      expect(dec.success, isFalse);
      // The HMAC no longer matches, so this must look like a wrong password.
      expect(dec.error, 'WRONG_PASSWORD');
    });

    test('unknown V4 layout version is rejected', () async {
      final src = _tmpFile('tamper_ver.bin', utf8.encode('version bound'));
      final enc = await _encryptV4(src.path, 'pw-tamper', null);
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final blob = File(enc.outputPath!).readAsBytesSync();
      blob[12] = 0x7F; // layout version byte
      final broken = _tmpFile('tamper_ver_broken.VCT', blob);

      final dec = await crypto.decryptFile(broken.path, 'pw-tamper', null);
      expect(dec.success, isFalse);
      expect(dec.error, 'UNSUPPORTED_FORMAT');
    });
  });

  // ============================================================
  // 9. v2.6.0 security audit fixes (V-01/V-02/V-05/V-08/V-14/V-16)
  // ============================================================
  group('v2.6.0 audit fixes', () {
    // V4 header geometry (see lib/crypto/vct_crypto.dart):
    //   magic 12 | ver 1 | flags 1 | realCtLen 8  = 22
    //   real slot  (salt 48 + nonces 36 + hmac 32) = 116  -> 22..138
    //   decoy slot                                  = 116  -> 138..254
    //   duress salt 48 + duress hmac 32             = 80   -> 254..334
    const headerLen = 334;
    const tagLen = 16;
    const realCtLenOff = 14;
    const realSlotStart = 22;
    const realSlotEnd = 138;
    const decoySlotStart = 138;
    const decoySlotEnd = 254;
    const duressSlotStart = 254;
    const duressSlotEnd = 334;

    int realCtLenOf(Uint8List blob) =>
        ByteData.sublistView(blob, realCtLenOff, realCtLenOff + 8)
            .getUint64(0, Endian.little);

    test('V-01: a real partition grafted into the decoy slot is rejected',
        () async {
      // Same payload size on both sides so the two body halves line up.
      final payload = List.generate(1024, (i) => i & 0xFF);
      final real = _tmpFile('real.txt', payload);
      final fake = _tmpFile('fake.txt', payload);

      final enc = await _encryptV4(real.path, 'real-pass', null,
          options: crypto.EncryptOptions(
            decoyPassword: 'decoy-pass',
            decoyFilePath: fake.path,
          ));
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final blob = File(enc.outputPath!).readAsBytesSync();
      final realCtLen = realCtLenOf(blob);

      // Move the real slot's header + body onto the decoy slot.
      blob.setRange(decoySlotStart, decoySlotEnd,
          blob.sublist(realSlotStart, realSlotEnd));
      blob.setRange(headerLen + realCtLen + tagLen, blob.length,
          blob.sublist(headerLen, headerLen + realCtLen + tagLen));
      // Break the real slot's HMAC so only the grafted slot verifies.
      blob[realSlotStart + 48 + 36] ^= 0x01;

      final broken = _tmpFile('slot_swap.VCT', blob);
      final dec = await crypto.decryptFile(broken.path, 'real-pass', null);
      expect(dec.success, isFalse);
      // Verified as the decoy slot -> the slot id in the AAD no longer
      // matches the ciphertext, so GCM fails.
      expect(dec.error, 'CORRUPT');
    });

    test('V-02: a duress slot grafted from another file is rejected', () async {
      final a = _tmpFile('a.txt', utf8.encode('file A'));
      final b = _tmpFile('b.txt', utf8.encode('file B'));

      final encA = await _encryptV4(a.path, 'same-pass', null,
          options: const crypto.EncryptOptions(duressPassword: 'duress-one'));
      final encB = await _encryptV4(b.path, 'same-pass', null,
          options: const crypto.EncryptOptions(duressPassword: 'duress-two'));
      expect(encA.success, isTrue, reason: encA.error ?? '');
      expect(encB.success, isTrue, reason: encB.error ?? '');

      final blobA = File(encA.outputPath!).readAsBytesSync();
      final blobB = File(encB.outputPath!).readAsBytesSync();
      // Graft B's duress salt + HMAC onto A.
      blobA.setRange(duressSlotStart, duressSlotEnd,
          blobB.sublist(duressSlotStart, duressSlotEnd));

      final broken = _tmpFile('duress_graft.VCT', blobA);
      final dec = await crypto.decryptFile(broken.path, 'same-pass', null);
      expect(dec.success, isFalse);
      expect(dec.error, 'CORRUPT');
    });

    test('V-05: the encrypted output name does not echo the original',
        () async {
      final src =
          _tmpFile('offshore-bank-credentials.docx', utf8.encode('top secret'));
      final enc = await _encryptV4(src.path, 'pass1234', null);
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final name = enc.outputPath!.split(Platform.pathSeparator).last;
      expect(name, matches(RegExp(r'^vct-[0-9a-f]{32}\.VCT$')));

      // The real name still travels inside the encrypted payload.
      final dec = await crypto.decryptFile(enc.outputPath!, 'pass1234', null);
      expect(dec.success, isTrue, reason: dec.error ?? '');
      expect(dec.originalName, 'offshore-bank-credentials.docx');
    });

    test('V-08: file passwords shorter than 8 runes are rejected', () async {
      final src = _tmpFile('pw.bin', utf8.encode('payload'));

      for (final short in ['abc', 'short12', '密码四个']) {
        final enc = await _encryptV4(src.path, short, null);
        expect(enc.success, isFalse, reason: short);
        expect(enc.error, 'PASSWORD_TOO_SHORT', reason: short);
      }

      // Runes, not UTF-16 code units: 8 emoji = 8 runes = accepted.
      final emojiOk = await _encryptV4(src.path, '😀' * 8, null);
      expect(emojiOk.success, isTrue, reason: emojiOk.error ?? '');
      final dec = await crypto.decryptFile(emojiOk.outputPath!, '😀' * 8, null);
      expect(dec.success, isTrue, reason: dec.error ?? '');

      // 7 emoji = 7 runes = rejected (16 UTF-16 units would have passed
      // the old .length check).
      final emojiShort = await _encryptV4(src.path, '😀' * 7, null);
      expect(emojiShort.success, isFalse);
      expect(emojiShort.error, 'PASSWORD_TOO_SHORT');
    });

    test('V-14: a tampered private-key name fails the wrap password check',
        () async {
      final (_, priv) = keys.generateKeyPair('Tommy');
      final wrapped = await priv.serializeWrapped('hunter22');

      final tampered = Uint8List.fromList(wrapped);
      tampered[12] ^= 0x01; // first byte of the embedded key name

      expect(
        () => keys.VctPrivateKey.parseWrapped(tampered, 'hunter22'),
        throwsA(isA<keys.KeyFileException>()
            .having((e) => e.code, 'code', keys.errWrongKeyPassword)),
      );
    });

    test('V-14: wrapping a private key with a short password is refused',
        () async {
      final (_, priv) = keys.generateKeyPair('Tommy');
      expect(
        () => priv.serializeWrapped('short'),
        throwsA(isA<keys.KeyFileException>()
            .having((e) => e.code, 'code', keys.errWeakKeyPassword)),
      );
    });

    test('V-16: bidi overrides and zero-width characters are stripped', () {
      // The override itself is removed; the remaining characters keep
      // their real order, so the spoofed extension can no longer render
      // as "photoexe.jpg" in a file manager.
      final spoof = crypto.sanitizeFileName('photo\u202Efdp.exe');
      expect(spoof.contains('\u202E'), isFalse, reason: spoof);
      expect(spoof, 'photofdp.exe');

      final zw = crypto.sanitizeFileName('in\u200Bvoice\uFEFF.pdf');
      expect(zw, 'invoice.pdf');

      // Stripping everything still leaves a usable fallback.
      final onlyBidi = crypto.sanitizeFileName('\u202E\u200B');
      expect(onlyBidi, isNotEmpty);
    });
  });

  // ============================================================
  // 10. G-3 - truncation / bit-flip must fail closed
  //
  // The point of fix-02 is that the engine never accepts a damaged
  // container and never shreds an original after a failed check. These
  // tests mutate a real V4 and a real V3 file (last byte cut, body byte
  // flipped) and assert: no success, an error code, and the input file
  // left byte-for-byte intact.
  // ============================================================
  group('G-3 - truncated / flipped ciphertext fails closed', () {
    test('V4 truncated tag is rejected and the input is untouched', () async {
      final payload = List.generate(1024, (i) => (i * 7 + 3) & 0xFF);
      final src = _tmpFile('g3_v4_src.bin', payload);
      final enc = await _encryptV4(src.path, 'g3-pass-2026', null);
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final original = File(enc.outputPath!).readAsBytesSync();
      // Cut the real partition's tag (and everything after it). A one-byte
      // cut would only damage the unused decoy tail, which the real
      // password cannot authenticate - that is not a real truncation.
      final realCtLen =
          ByteData.sublistView(original, 14, 22).getUint64(0, Endian.little);
      final broken = _tmpFile(
        'g3_v4_trunc.VCT',
        original.sublist(0, 334 + realCtLen.toInt()),
      );
      final before = File(broken.path).readAsBytesSync();

      final dec = await crypto.decryptFile(broken.path, 'g3-pass-2026', null);
      expect(dec.success, isFalse);
      expect(dec.error, isNotNull);
      // A failed decrypt must not damage or delete the container.
      expect(File(broken.path).existsSync(), isTrue);
      expect(File(broken.path).readAsBytesSync(), equals(before));
    });

    test('V4 flipped body byte is rejected', () async {
      final src =
          _tmpFile('g3_v4_body.bin', utf8.encode('g3 body integrity test'));
      final enc = await _encryptV4(src.path, 'g3-pass-2026', null);
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final blob = File(enc.outputPath!).readAsBytesSync();
      // 334-byte header + first real ciphertext byte.
      blob[400] ^= 0x80;
      final broken = _tmpFile('g3_v4_flip.VCT', blob);
      final before = File(broken.path).readAsBytesSync();

      final dec = await crypto.decryptFile(broken.path, 'g3-pass-2026', null);
      expect(dec.success, isFalse);
      expect(File(broken.path).readAsBytesSync(), equals(before));
    });

    test('V3 truncated envelope is rejected', () async {
      final src =
          _tmpFile('g3_v3_src.bin', utf8.encode('post-quantum g3 payload'));
      final (pub, priv) = keys.generateKeyPair('G3');
      final enc = await crypto.encryptFileHybrid(
        src.path,
        crypto.HybridEncryptOptions(password: 'g3-pass-2026', recipient: pub),
        null,
      );
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final original = File(enc.outputPath!).readAsBytesSync();
      final broken = _tmpFile(
        'g3_v3_trunc.VCT',
        original.sublist(0, original.length - 4),
      );
      final before = File(broken.path).readAsBytesSync();

      final decPw = await crypto.decryptFile(broken.path, 'g3-pass-2026', null);
      expect(decPw.success, isFalse);
      final decKey = await crypto.decryptFileWithKey(broken.path, priv, null);
      expect(decKey.success, isFalse);
      expect(File(broken.path).readAsBytesSync(), equals(before));
    });

    test('V3 flipped body byte is rejected', () async {
      final src =
          _tmpFile('g3_v3_body.bin', utf8.encode('g3 v3 body integrity'));
      final (pub, _) = keys.generateKeyPair('G3b');
      final enc = await crypto.encryptFileHybrid(
        src.path,
        crypto.HybridEncryptOptions(password: 'g3-pass-2026', recipient: pub),
        null,
      );
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final blob = File(enc.outputPath!).readAsBytesSync();
      // V3 header is 1394 bytes; flip the last byte of the body tag.
      blob[blob.length - 1] ^= 0x01;
      final broken = _tmpFile('g3_v3_flip.VCT', blob);
      final before = File(broken.path).readAsBytesSync();

      final dec = await crypto.decryptFile(broken.path, 'g3-pass-2026', null);
      expect(dec.success, isFalse);
      expect(File(broken.path).readAsBytesSync(), equals(before));
    });
  });

  // ============================================================
  // 11. X-01 / X-02 / X-05 / N-06 / N-08 - v2.7.5 regressions
  // ============================================================
  group('v2.7.5 audit regressions', () {
    test('X-01: flipped V3 channel flags do not break password decrypt',
        () async {
      final src = _tmpFile('x01_pw.bin', utf8.encode('flags test'));
      final enc = await crypto.encryptFileHybrid(
        src.path,
        const crypto.HybridEncryptOptions(password: 'x01-pass-2026'),
        null,
      );
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final blob = File(enc.outputPath!).readAsBytesSync();
      expect(blob[13] & 0x01, isNot(0), reason: 'password flag should be set');
      blob[13] ^= 0x03; // clear password bit, set KEM bit
      final broken = _tmpFile('x01_pw_flip.VCT', blob);

      final dec = await crypto.decryptFile(broken.path, 'x01-pass-2026', null);
      expect(dec.success, isTrue, reason: dec.error ?? '');
      expect(
          File(dec.outputPath!).readAsBytesSync(), utf8.encode('flags test'));
    });

    test('X-01: flipped V3 flags do not break key decrypt', () async {
      final src = _tmpFile('x01_key.bin', utf8.encode('key flags test'));
      final (pub, priv) = keys.generateKeyPair('X01');
      final enc = await crypto.encryptFileHybrid(
        src.path,
        crypto.HybridEncryptOptions(recipient: pub),
        null,
      );
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final blob = File(enc.outputPath!).readAsBytesSync();
      blob[13] = 0x01; // lie: claim password-only
      final broken = _tmpFile('x01_key_flip.VCT', blob);

      final dec = await crypto.decryptFileWithKey(broken.path, priv, null);
      expect(dec.success, isTrue, reason: dec.error ?? '');
    });

    test('X-02: decrypted originalName is sanitised', () async {
      final src = _tmpFile('photo\u202Egpj.exe', utf8.encode('bidi'));
      final enc = await _encryptV4(src.path, 'x02-pass-2026', null);
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final dec =
          await crypto.decryptFile(enc.outputPath!, 'x02-pass-2026', null);
      expect(dec.success, isTrue, reason: dec.error ?? '');
      expect(dec.originalName!.contains('\u202E'), isFalse);
    });

    test('X-05: decoy partition is verified before shredding', () async {
      // Encrypt-with-shred now re-decrypts the real and decoy partitions
      // (two extra 600K PBKDF2 runs), then the test opens both again.
      // On a 2-core CI runner this exceeds the default 30 s limit.
      final src = _tmpFile('x05_real.bin', utf8.encode('real data here'));
      final decoy = _tmpFile('x05_decoy.bin', utf8.encode('decoy data here'));
      final enc = await _encryptV4(
        src.path,
        'x05-pass-2026',
        null,
        options: crypto.EncryptOptions(
          decoyPassword: 'x05-decoy-2026',
          decoyFilePath: decoy.path,
          shredOriginal: true,
        ),
      );
      expect(enc.success, isTrue, reason: enc.error ?? '');
      expect(File(src.path).existsSync(), isFalse);

      // Both passwords still open their partition.
      final real =
          await crypto.decryptFile(enc.outputPath!, 'x05-pass-2026', null);
      expect(real.success, isTrue, reason: real.error ?? '');
      final fake =
          await crypto.decryptFile(enc.outputPath!, 'x05-decoy-2026', null);
      expect(fake.success, isTrue, reason: fake.error ?? '');
      expect(fake.isDecoy, isTrue);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('N-06 / N-08: leaked and near-repeated passwords score low', () {
      expect(PasswordStrength.estimateBits('P@ssw0rd1'), 0);
      expect(PasswordStrength.estimateBits('aaaaaaaa1'), lessThan(40));
      expect(PasswordStrength.estimateBits('abcd1234'), lessThan(40));
    });
  });

  // ============================================================
  // 12. v2.7.6 - Y-01 / Y-03 / Y-06 regressions
  // ============================================================
  group('v2.7.6 audit regressions', () {
    test('Y-01: tiny file with shredOriginal is not falsely rejected',
        () async {
      final src = _tmpFile('y01_tiny.bin', List<int>.filled(8, 0x41));
      final enc = await _encryptV4(
        src.path,
        'y01-pass-2026',
        null,
        options: const crypto.EncryptOptions(shredOriginal: true),
      );
      expect(enc.success, isTrue, reason: enc.error ?? '');
      expect(File(src.path).existsSync(), isFalse);
      expect(File(enc.outputPath!).existsSync(), isTrue);
      final dec =
          await crypto.decryptFile(enc.outputPath!, 'y01-pass-2026', null);
      expect(dec.success, isTrue, reason: dec.error ?? '');
      expect(File(dec.outputPath!).lengthSync(), 8);
    });

    test('Y-03: prefix/middle repeats and long units are caught', () {
      expect(PasswordStrength.estimateBits('1aaaaaaaa'), lessThan(40));
      expect(PasswordStrength.estimateBits('aaaa1aaaa'), lessThan(40));
      final long = 'abcdefghij' * 3;
      expect(PasswordStrength.estimateBits(long), lessThan(80));
    });

    test('Y-06: decrypt output equal to the container is rejected', () async {
      final src = _tmpFile('y06.bin', utf8.encode('same path guard'));
      final enc = await _encryptV4(src.path, 'y06-pass-2026', null);
      expect(enc.success, isTrue, reason: enc.error ?? '');

      final dec = await crypto.decryptFile(
        enc.outputPath!,
        'y06-pass-2026',
        null,
        outputPath: enc.outputPath,
      );
      expect(dec.success, isFalse);
      expect(dec.error, 'OUTPUT_SAME_AS_INPUT');
      // The container must still be intact.
      expect(detectFormatOf(enc.outputPath!), crypto.fmtV4);
    });
  });

  group('v2.7.6 i18n', () {
    test('Vietnamese resolves exact and templated strings', () {
      const vi = AppStrings(AppLanguage.vietnamese);
      expect(vi.lang.code, 'vi');
      expect(vi.settingsTitle, 'Cài đặt');
      expect(vi.updateAvailableBody('v2.7.6', 'v2.7.5'),
          'VCTCrypt v2.7.6 đã có. Bạn đang dùng v2.7.5.');
      expect(vi.aboutLocalNote, startsWith('VCTCrypt không có hoạt động mạng'));
    });

    test('English is unchanged', () {
      const en = AppStrings(AppLanguage.english);
      expect(en.settingsTitle, 'Settings');
      expect(en.updateAvailableBody('v2.7.6', 'v2.7.5'),
          'VCTCrypt v2.7.6 is available. You have v2.7.5.');
    });
  });

  // ============================================================
  // 13. v3.0.2 regressions (AF-07 / AH-05 / 补充-4)
  // ============================================================
  group('v3.0.2 name and legacy-key regressions', () {
    test('AF-07: CONIN\$ / CONOUT\$ are treated as Windows reserved names', () {
      expect(names.sanitizeFileName('CONIN\$.txt'), '_CONIN\$.txt');
      expect(names.sanitizeFileName('conout\$.log'), '_conout\$.log');
      expect(names.sanitizeFileName('CON.txt'), '_CON.txt');
    });

    test('AH-05: UTF-8 truncation stops on a character boundary', () {
      final long = '中' * 100; // 300 UTF-8 bytes
      final cut = names.truncateUtf8(long, 200);
      expect(utf8.encode(cut).length, 198);
      expect(cut.contains('\uFFFD'), isFalse);
      final safe = names.sanitizeFileName(long);
      expect(utf8.encode(safe).length, lessThanOrEqualTo(200));
      expect(safe.contains('\uFFFD'), isFalse);
      final ascii = names.truncateUtf8('a' * 250, 200);
      expect(ascii.length, 200);
    });

    test('补充-4: legacy kpar 0x03 private containers are flagged', () {
      final legacy = Uint8List.fromList([
        ...utf8.encode(keys.keyMagic),
        keys.keyTypePrivate,
        keys.kparMlKem768,
        0,
        0,
      ]);
      final authed = Uint8List.fromList(legacy)
        ..[keys.keyMagic.length + 1] = keys.kparMlKem768Authed;
      final pub = Uint8List.fromList(legacy)
        ..[keys.keyMagic.length] = keys.keyTypePublic;
      expect(keys.isLegacyKeyNameUnauthenticated(legacy), isTrue);
      expect(keys.isLegacyKeyNameUnauthenticated(authed), isFalse);
      expect(keys.isLegacyKeyNameUnauthenticated(pub), isFalse);
    });
  });

  // ============================================================
  // 14. v3.0.3 regressions (AI-03 launch args)
  // ============================================================
  group('v3.0.3 launch argument parsing (AI-03)', () {
    test('separator allows dash-prefixed paths and literal options', () {
      final a = launch.parseLaunchArgs(['--', '-invoice.pdf']);
      expect(a.path, '-invoice.pdf');
      expect(a.decrypt, isFalse);

      final b = launch.parseLaunchArgs(['--decrypt', '--', '-x.vct']);
      expect(b.path, '-x.vct');
      expect(b.decrypt, isTrue);

      final c = launch.parseLaunchArgs(['--', '--decrypt', 'extra.vct']);
      expect(c.path, '--decrypt');
      expect(c.decrypt, isFalse);
    });

    test('unknown options before -- are skipped, not treated as paths', () {
      final a = launch.parseLaunchArgs(['--help']);
      expect(a.path, isNull);
      expect(a.decrypt, isFalse);

      final b = launch.parseLaunchArgs(['--version', '--dart-define=X']);
      expect(b.path, isNull);

      final c = launch.parseLaunchArgs(['--unknown', 'report.vct']);
      expect(c.path, 'report.vct');

      final d = launch.parseLaunchArgs(['-d', 'report.vct']);
      expect(d.path, 'report.vct');
      expect(d.decrypt, isTrue);
    });
  });
}

int detectFormatOf(String path) =>
    crypto.detectFormat(File(path).readAsBytesSync());
