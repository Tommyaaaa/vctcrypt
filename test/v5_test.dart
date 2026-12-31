import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hashlib/hashlib.dart' as hashlib;
import 'package:vctcrypt/core/vct_core.dart';

const _fast = V5Params(
  memoryKib: 8192,
  iterations: 1,
  parallelism: 1,
  chunkSize: 4096,
);

Directory _tmp() => Directory.systemTemp.createTempSync('v5_test_');

void _rm(Directory d) {
  try {
    d.deleteSync(recursive: true);
  } catch (_) {}
}

Uint8List _bytes(int n, int seed) {
  final b = Uint8List(n);
  for (var i = 0; i < n; i++) {
    b[i] = (seed * 31 + i * 17 + (i >> 8)) & 0xFF;
  }
  return b;
}

String _write(Directory d, String name, List<int> data) {
  final f = File('${d.path}/$name');
  f.writeAsBytesSync(data, flush: true);
  return f.path;
}

Future<String> _enc(
  String input,
  String out, {
  String password = 'correct-horse-1',
  List<VctPublicKey> recipients = const [],
  String? decoyPassword,
  String? decoyFile,
  String? duressPassword,
  bool shred = false,
}) async {
  final r = await encryptFile(
    input,
    password,
    null,
    options: EncryptOptions(
      recipients: recipients,
      decoyPassword: decoyPassword,
      decoyFilePath: decoyFile,
      duressPassword: duressPassword,
      shredOriginal: shred,
      v5Params: _fast,
    ),
    outputPath: out,
  );
  expect(r.success, isTrue, reason: 'encrypt failed: ${r.error}');
  expect(detectFormat(File(out).readAsBytesSync()), fmtV5);
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('V5 password roundtrip across several chunks', () async {
    final d = _tmp();
    try {
      final data = _bytes(20000, 3);
      final input = _write(d, 'report-中文.txt', data);
      final out = '${d.path}/out.vct';
      await _enc(input, out);
      final res = await decryptFile(out, 'correct-horse-1', null);
      expect(res.success, isTrue, reason: res.error);
      expect(res.originalName, 'report-中文.txt');
      expect(res.outputSize, data.length);
      expect(File(res.outputPath!).readAsBytesSync(), data);
    } finally {
      _rm(d);
    }
  });

  test('V5 empty file is rejected', () async {
    final d = _tmp();
    try {
      final input = _write(d, 'empty.bin', const []);
      final r = await encryptFile(
        input,
        'correct-horse-1',
        null,
        outputPath: '${d.path}/o.vct',
        options: const EncryptOptions(v5Params: _fast),
      );
      expect(r.success, isFalse);
      expect(r.error, 'EMPTY_FILE');
    } finally {
      _rm(d);
    }
  });

  test('V5 wrong password and missing channel', () async {
    final d = _tmp();
    try {
      final input = _write(d, 'a.bin', _bytes(1000, 1));
      final out = '${d.path}/a.vct';
      await _enc(input, out);
      final bad = await decryptFile(out, 'wrong-password-1', null);
      expect(bad.success, isFalse);
      expect(bad.error, 'WRONG_PASSWORD');
      expect(File(out).existsSync(), isTrue);

      final r = await encryptFile(
        input,
        '',
        null,
        outputPath: '${d.path}/none.vct',
        options: const EncryptOptions(v5Params: _fast),
      );
      expect(r.success, isFalse);
      expect(r.error, 'NO_UNLOCK_CHANNEL');
    } finally {
      _rm(d);
    }
  });

  test('V5 chunk tamper / reorder / truncate / append / header tamper',
      () async {
    final d = _tmp();
    try {
      final data = _bytes(20000, 7);
      final input = _write(d, 'data.bin', data);
      final out = '${d.path}/data.vct';
      await _enc(input, out);
      final orig = File(out).readAsBytesSync();
      final info = parseV5Prefix(Uint8List.fromList(orig.sublist(0, 52)))!;
      final headerLen = info.headerLen;
      final bodyLen = orig.length - headerLen;

      Future<String?> tryDecrypt(List<int> bytes) async {
        final p = '${d.path}/t.vct';
        File(p).writeAsBytesSync(bytes, flush: true);
        final r = await decryptFile(p, 'correct-horse-1', null,
            outputPath: '${d.path}/plain.out');
        if (r.success) return null;
        return r.error;
      }

      // Flip one byte in the first chunk ciphertext.
      final flip = Uint8List.fromList(orig);
      flip[headerLen + 10] ^= 0x01;
      expect(await tryDecrypt(flip), 'CORRUPT');

      // Swap two equal-size middle chunks (chunk index must be in AAD).
      final cs = info.chunkSize;
      final swap = Uint8List.fromList(orig);
      final a = headerLen + cs + 16;
      final b = headerLen + 2 * (cs + 16);
      final tmp = Uint8List.fromList(swap.sublist(a, a + cs + 16));
      swap.setRange(a, a + cs + 16, swap.sublist(b, b + cs + 16));
      swap.setRange(b, b + cs + 16, tmp);
      expect(await tryDecrypt(swap), 'CORRUPT');

      // Truncate by one byte.
      expect(await tryDecrypt(orig.sublist(0, orig.length - 1)), 'CORRUPT');

      // Append a byte.
      expect(await tryDecrypt([...orig, 0]), 'TRAILING_DATA');

      // Flip a prefix byte (argon memory parameter out of range).
      final badPrefix = Uint8List.fromList(orig);
      badPrefix[36] ^= 0x10;
      expect(await tryDecrypt(badPrefix), 'CORRUPT');

      // An in-range parameter change still fails authentication.
      final badParam = Uint8List.fromList(orig);
      badParam[34] ^= 0x01;
      expect(await tryDecrypt(badParam), 'WRONG_PASSWORD');

      // Flip a header MAC byte.
      final badMac = Uint8List.fromList(orig);
      badMac[headerLen - 40] ^= 0x01;
      expect(await tryDecrypt(badMac), 'WRONG_PASSWORD');

      // Flip a byte in the real password wrap.
      final badWrap = Uint8List.fromList(orig);
      badWrap[90] ^= 0x01;
      expect(await tryDecrypt(badWrap), 'WRONG_PASSWORD');

      // Original still decrypts and body size is as expected.
      expect(bodyLen,
          2 * (info.realPlainLen + 16 * ((info.realPlainLen + cs - 1) ~/ cs)));
    } finally {
      _rm(d);
    }
  });

  test('V5 multi-recipient: two keys + password', () async {
    final d = _tmp();
    try {
      final (pub1, priv1) = generateKeyPair('Alice');
      final (pub2, priv2) = generateKeyPair('Bob');
      final (_, priv3) = generateKeyPair('Carol');
      final data = _bytes(9000, 11);
      final input = _write(d, 'multi.bin', data);
      final out = '${d.path}/multi.vct';
      await _enc(input, out, recipients: [pub1, pub2]);

      final byPw = await decryptFile(out, 'correct-horse-1', null);
      expect(byPw.success, isTrue, reason: byPw.error);
      expect(File(byPw.outputPath!).readAsBytesSync(), data);

      for (final priv in [priv1, priv2]) {
        final r = await decryptFileWithKey(out, priv, null);
        expect(r.success, isTrue, reason: r.error);
        expect(File(r.outputPath!).readAsBytesSync(), data);
      }
      final bad = await decryptFileWithKey(out, priv3, null);
      expect(bad.success, isFalse);
      expect(bad.error, 'KEY_NOT_APPLICABLE');

      // Key-only file (no password).
      final keyOnly = '${d.path}/keyonly.vct';
      await _enc(input, keyOnly, password: '', recipients: [pub2]);
      final r2 = await decryptFileWithKey(keyOnly, priv2, null);
      expect(r2.success, isTrue, reason: r2.error);
      expect(File(r2.outputPath!).readAsBytesSync(), data);
      final pwAttempt = await decryptFile(keyOnly, 'correct-horse-1', null);
      expect(pwAttempt.success, isFalse);
      expect(pwAttempt.error, 'WRONG_PASSWORD');
    } finally {
      _rm(d);
    }
  });

  test('V5 decoy + duress + equal-length filler', () async {
    final d = _tmp();
    try {
      final real = _bytes(5000, 21);
      final decoy = _bytes(7000, 22);
      final realPath = _write(d, 'real.bin', real);
      final decoyPath = _write(d, 'decoy.bin', decoy);
      final out = '${d.path}/deny.vct';
      await _enc(
        realPath,
        out,
        decoyPassword: 'decoy-password-1',
        decoyFile: decoyPath,
        duressPassword: 'duress-password-1',
      );

      final rReal = await decryptFile(out, 'correct-horse-1', null);
      expect(rReal.success, isTrue, reason: rReal.error);
      expect(rReal.isDecoy, isFalse);
      expect(File(rReal.outputPath!).readAsBytesSync(), real);

      final rDecoy = await decryptFile(out, 'decoy-password-1', null);
      expect(rDecoy.success, isTrue, reason: rDecoy.error);
      expect(rDecoy.isDecoy, isTrue);
      expect(File(rDecoy.outputPath!).readAsBytesSync(), decoy);

      // Equal-length filler: same-size real/decoy inputs -> same container
      // size with and without a decoy password.
      final sameA = _write(d, 'sameA.bin', _bytes(6000, 30));
      final sameB = _write(d, 'sameB.bin', _bytes(6000, 31));
      final noDecoyOut = '${d.path}/nodecoy.vct';
      final decoyOut = '${d.path}/withdecoy.vct';
      await _enc(sameA, noDecoyOut);
      await _enc(sameA, decoyOut,
          decoyPassword: 'decoy-password-2', decoyFile: sameB);
      expect(File(noDecoyOut).lengthSync(), File(decoyOut).lengthSync());

      // Duress destroys the container and reports WRONG_PASSWORD.
      final dup = '${d.path}/duress.vct';
      await _enc(realPath, dup, duressPassword: 'duress-password-1');
      final rDur = await decryptFile(dup, 'duress-password-1', null);
      expect(rDur.success, isFalse);
      expect(rDur.error, 'WRONG_PASSWORD');
      expect(rDur.duressTriggered, isTrue);
      expect(File(dup).existsSync(), isFalse);
    } finally {
      _rm(d);
    }
  });

  test('V5 shredOriginal verifies output before deleting input', () async {
    final d = _tmp();
    try {
      final data = _bytes(12000, 41);
      final input = _write(d, 'shred.bin', data);
      final out = '${d.path}/shred.vct';
      await _enc(input, out, shred: true);
      expect(File(input).existsSync(), isFalse);
      final r = await decryptFile(out, 'correct-horse-1', null);
      expect(r.success, isTrue, reason: r.error);
      expect(File(r.outputPath!).readAsBytesSync(), data);
    } finally {
      _rm(d);
    }
  });

  test('V5 default encryptFile is V5; legacy V4 flag still works', () async {
    final d = _tmp();
    try {
      final data = _bytes(3000, 51);
      final input = _write(d, 'legacy.bin', data);

      final v5out = '${d.path}/v5.vct';
      final r5 =
          await encryptFile(input, 'correct-horse-1', null, outputPath: v5out);
      expect(r5.success, isTrue, reason: r5.error);
      expect(detectFormat(File(v5out).readAsBytesSync()), fmtV5);
      final info = inspectVctFile(v5out);
      expect(info.isV5, isTrue);
      expect(info.headerLen, 340);
      final d5 = await decryptFile(v5out, 'correct-horse-1', null);
      expect(d5.success, isTrue, reason: d5.error);

      final v4out = '${d.path}/v4.vct';
      final r4 = await encryptFile(input, 'correct-horse-1', null,
          outputPath: v4out, options: const EncryptOptions(legacyV4: true));
      expect(r4.success, isTrue, reason: r4.error);
      expect(detectFormat(File(v4out).readAsBytesSync()), fmtV4);
      final d4 = await decryptFile(v4out, 'correct-horse-1', null);
      expect(d4.success, isTrue, reason: d4.error);
      expect(File(d4.outputPath!).readAsBytesSync(), data);
    } finally {
      _rm(d);
    }
  });

  test('V5 key slot tamper is rejected', () async {
    final d = _tmp();
    try {
      final (pub, priv) = generateKeyPair('Tamper');
      final data = _bytes(5000, 61);
      final input = _write(d, 'k.bin', data);
      final out = '${d.path}/k.vct';
      await _enc(input, out, password: '', recipients: [pub]);
      final bytes = File(out).readAsBytesSync();
      // First recipient slot starts at offset 276; flip a KEM ciphertext byte.
      final bad = Uint8List.fromList(bytes);
      bad[276 + 100] ^= 0x01;
      final p = '${d.path}/bad.vct';
      File(p).writeAsBytesSync(bad, flush: true);
      final r = await decryptFileWithKey(p, priv, null);
      expect(r.success, isFalse);
      expect(r.error, 'KEY_NOT_APPLICABLE');

      // Flipping a body byte after a valid key still fails.
      final badBody = Uint8List.fromList(bytes);
      final info = parseV5Prefix(Uint8List.fromList(bytes.sublist(0, 52)))!;
      badBody[info.headerLen + 5] ^= 0x01;
      File(p).writeAsBytesSync(badBody, flush: true);
      final r2 = await decryptFileWithKey(p, priv, null);
      expect(r2.success, isFalse);
      expect(r2.error, 'CORRUPT');
    } finally {
      _rm(d);
    }
  });

  test('V5 decoy filler comes from a CSPRNG, not a 32-bit PRNG (AF-01)',
      () async {
    final d = _tmp();
    try {
      final input = _write(d, 'f.bin', _bytes(10000, 7));
      final out1 = '${d.path}/f1.vct';
      await _enc(input, out1, password: 'correct-horse-1');
      final b1 = File(out1).readAsBytesSync();
      final info = parseV5Prefix(Uint8List.fromList(b1.sublist(0, 52)))!;
      final numChunks =
          (info.realPlainLen + info.chunkSize - 1) ~/ info.chunkSize;
      final bodyLen = info.realPlainLen + numChunks * 16;
      expect(b1.length, info.headerLen + 2 * bodyLen);
      final decoy1 =
          b1.sublist(info.headerLen + bodyLen, info.headerLen + 2 * bodyLen);

      // The old filler was xorshift32 seeded from 4 bytes: the next output
      // word could be predicted from the first one.
      final seed =
          ByteData.sublistView(Uint8List.fromList(decoy1.sublist(0, 4)))
              .getUint32(0, Endian.little);
      final next =
          ByteData.sublistView(Uint8List.fromList(decoy1.sublist(4, 8)))
              .getUint32(0, Endian.little);
      int xs(int x, int a, int b, int c) {
        x ^= (x << a) & 0xFFFFFFFF;
        x ^= x >>> b;
        x ^= (x << c) & 0xFFFFFFFF;
        return x & 0xFFFFFFFF;
      }

      for (final (a, b, c) in [
        (13, 17, 5),
        (13, 7, 17),
        (5, 17, 13),
        (7, 9, 13),
      ]) {
        expect(xs(seed | 1, a, b, c), isNot(next));
        expect(xs(seed, a, b, c), isNot(next));
      }

      // Two encryptions of the same plaintext must not share filler, and
      // the filler must not be a constant/zero run.
      final out2 = '${d.path}/f2.vct';
      await _enc(input, out2, password: 'correct-horse-1');
      final b2 = File(out2).readAsBytesSync();
      final decoy2 =
          b2.sublist(info.headerLen + bodyLen, info.headerLen + 2 * bodyLen);
      expect(decoy1, isNot(equals(decoy2)));
      expect(decoy1.toSet().length, greaterThan(200));
    } finally {
      _rm(d);
    }
  });

  test('V5 rejects decoy combined with recipient keys (AF-11)', () async {
    final d = _tmp();
    try {
      final (pub, _) = generateKeyPair('R');
      final input = _write(d, 'r.bin', _bytes(1200, 2));
      final decoy = _write(d, 'decoy.bin', _bytes(1200, 3));
      final r = await encryptFile(
        input,
        'correct-horse-1',
        null,
        outputPath: '${d.path}/out.vct',
        options: EncryptOptions(
          recipients: [pub],
          decoyPassword: 'decoy-pass-1',
          decoyFilePath: decoy,
          v5Params: _fast,
        ),
      );
      expect(r.success, isFalse);
      expect(r.error, 'DECOY_WITH_RECIPIENTS');
      expect(File('${d.path}/out.vct').existsSync(), isFalse);
    } finally {
      _rm(d);
    }
  });

  test('V5 duress destroys tampered containers before validation (AF-12)',
      () async {
    final d = _tmp();
    try {
      for (final tamper in ['append', 'truncate', 'flags']) {
        final input = _write(d, 'du_$tamper.bin', _bytes(12000, 9));
        final out = '${d.path}/du_$tamper.vct';
        await _enc(input, out,
            password: 'correct-horse-1', duressPassword: 'duress-pass-1');
        final bytes = File(out).readAsBytesSync();
        final bad = Uint8List.fromList(bytes);
        if (tamper == 'append') {
          File(out).writeAsBytesSync([...bad, 0x42], flush: true);
        } else if (tamper == 'truncate') {
          File(out)
              .writeAsBytesSync(bad.sublist(0, bad.length - 1), flush: true);
        } else {
          bad[13] = 1; // flags byte
          File(out).writeAsBytesSync(bad, flush: true);
        }
        final r = await decryptFile(out, 'duress-pass-1', null);
        expect(r.success, isFalse, reason: tamper);
        expect(r.duressTriggered, isTrue, reason: tamper);
        expect(File(out).existsSync(), isFalse, reason: tamper);
        // Second attempt sees the container gone (documented behaviour).
        final r2 = await decryptFile(out, 'duress-pass-1', null);
        expect(r2.success, isFalse, reason: tamper);

        // Control: an intact copy still opens with the real password.
        File(out).writeAsBytesSync(bytes, flush: true);
        final rr = await decryptFile(out, 'correct-horse-1', null);
        expect(rr.success, isTrue, reason: '$tamper: ${rr.error}');
      }
    } finally {
      _rm(d);
    }
  });

  test('V5 rejects out-of-range Argon2id parameters without heavy work (AF-16)',
      () async {
    final d = _tmp();
    try {
      final input = _write(d, 'p.bin', _bytes(2000, 5));
      final out = '${d.path}/p.vct';
      await _enc(input, out, password: 'correct-horse-1');
      final bad = Uint8List.fromList(File(out).readAsBytesSync());
      final bd = ByteData.sublistView(bad);
      // Old ceiling: 256 MiB / 10 iterations.
      bd.setUint32(34, 262144, Endian.little);
      bd.setUint32(38, 10, Endian.little);
      final p = '${d.path}/p_bad.vct';
      File(p).writeAsBytesSync(bad, flush: true);
      final sw = Stopwatch()..start();
      final r = await decryptFile(p, 'correct-horse-1', null);
      sw.stop();
      expect(r.success, isFalse);
      expect(r.error, 'CORRUPT');
      expect(sw.elapsedMilliseconds, lessThan(1000));

      // The encrypt side rejects params above the new cap too.
      final r2 = await encryptFile(
        input,
        'correct-horse-1',
        null,
        outputPath: '${d.path}/big.vct',
        options: const EncryptOptions(
          v5Params: V5Params(
            memoryKib: 131072,
            iterations: 10,
            parallelism: 1,
            chunkSize: 4096,
          ),
        ),
      );
      expect(r2.success, isFalse);
      expect(r2.error, 'BAD_PARAMS');
    } finally {
      _rm(d);
    }
  });

  // v3.0.2 (补充-2): pin the Argon2id implementation to the RFC 9106 §5.3
  // official test vector so a dependency upgrade cannot silently change
  // password derivation. (Our containers use Argon2id v1.3 without optional
  // secret/AD; this vector additionally checks parameters/version handling.)
  test('Argon2id matches RFC 9106 §5.3 official test vector', () {
    final a = hashlib.Argon2(
      type: hashlib.Argon2Type.argon2id,
      version: hashlib.Argon2Version.v13,
      parallelism: 4,
      memorySizeKB: 32,
      iterations: 3,
      hashLength: 32,
      salt: List<int>.filled(16, 0x02),
      key: List<int>.filled(8, 0x03),
      personalization: List<int>.filled(12, 0x04),
    );
    final out = a.convert(List<int>.filled(32, 0x01)).bytes;
    const expected =
        '0d640df58d78766c08c037a34a8b53c9d01ef0452d75b65eb52520e96b01e659';
    final hex = out.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    expect(hex, expected);
  });

  // v3.0.2 (AH-03 / 补充-1): a recipient key bypasses the password path's
  // duress tag, so combining recipients with a duress password is rejected
  // instead of silently arming a trap that can never fire.
  test('V5 rejects recipient keys combined with a duress password', () async {
    final d = _tmp();
    try {
      final input = _write(d, 'r.bin', _bytes(2000, 7));
      final (pub, _) = generateKeyPair('Alice');
      // KEM-only + duress.
      final r1 = await encryptFile(
        input,
        '',
        null,
        outputPath: '${d.path}/r1.vct',
        options: EncryptOptions(
          recipients: [pub],
          duressPassword: 'duress-pass-1',
        ),
      );
      expect(r1.success, isFalse);
      expect(r1.error, 'DURESS_WITHOUT_PASSWORD');
      // Hybrid password + recipient + duress is rejected too (the key
      // holder would bypass duress).
      final r2 = await encryptFile(
        input,
        'correct-horse-1',
        null,
        outputPath: '${d.path}/r2.vct',
        options: EncryptOptions(
          recipients: [pub],
          duressPassword: 'duress-pass-1',
        ),
      );
      expect(r2.success, isFalse);
      expect(r2.error, 'DURESS_WITHOUT_PASSWORD');
    } finally {
      _rm(d);
    }
  });

  // v3.0.3 (AI-01): helper used by the GUI advisory on the key path.
  test('v5HasRecipientSlots detects recipient-slot containers', () async {
    final d = _tmp();
    try {
      final input = _write(d, 'slot.bin', _bytes(4000, 21));
      final (pub, _) = generateKeyPair('Alice');
      final withKey = '${d.path}/withkey.vct';
      await _enc(input, withKey, password: '', recipients: [pub]);
      expect(v5HasRecipientSlots(withKey), isTrue);

      final pwOnly = '${d.path}/pwonly.vct';
      await _enc(input, pwOnly);
      expect(v5HasRecipientSlots(pwOnly), isFalse);
      expect(v5HasRecipientSlots('${d.path}/missing.vct'), isFalse);
    } finally {
      _rm(d);
    }
  });

  test('V5 shredOriginal also shreds the decoy source (AF-15)', () async {
    final d = _tmp();
    try {
      final realData = _bytes(6000, 11);
      final decoyData = _bytes(7000, 12);
      final input = _write(d, 'real.bin', realData);
      final decoy = _write(d, 'decoy.bin', decoyData);
      final out = '${d.path}/sh.vct';
      await _enc(
        input,
        out,
        password: 'correct-horse-1',
        decoyPassword: 'decoy-pass-1',
        decoyFile: decoy,
        shred: true,
      );
      expect(File(input).existsSync(), isFalse);
      expect(File(decoy).existsSync(), isFalse);

      final r = await decryptFile(out, 'decoy-pass-1', null,
          outputPath: '${d.path}/out_decoy.bin');
      expect(r.success, isTrue, reason: r.error);
      expect(File(r.outputPath!).readAsBytesSync(), decoyData);
      final r2 = await decryptFile(out, 'correct-horse-1', null,
          outputPath: '${d.path}/out_real.bin');
      expect(r2.success, isTrue, reason: r2.error);
      expect(File(r2.outputPath!).readAsBytesSync(), realData);
    } finally {
      _rm(d);
    }
  });
}
