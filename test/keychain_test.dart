import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vctcrypt/core/vct_core.dart';

Uint8List _key(int seed) {
  final b = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    b[i] = (seed * 13 + i * 7) & 0xFF;
  }
  return b;
}

void main() {
  test('keychain container roundtrip', () async {
    final (pub, priv) = generateKeyPair('Alice');
    final deviceKey = _key(1);
    final id = generateKeychainId();
    final bytes = await priv.serializeKeychain(id, deviceKey);

    expect(isKeychainKey(bytes), isTrue);
    expect(keychainKeyId(bytes), id);
    expect(keychainKeyName(bytes), 'Alice');
    expect(sniffKeyType(bytes), keyTypePrivate);
    expect(isKeychainKey(pub.serialize()), isFalse);
    expect(keychainKeyId(pub.serialize()), isNull);

    final opened = await VctPrivateKey.parseKeychain(bytes, deviceKey);
    expect(opened.name, 'Alice');
    expect(opened.dk, priv.dk);
    expect(opened.publicKey.ek, pub.ek);
  });

  test('keychain container rejects wrong device key and tampering', () async {
    final (_, priv) = generateKeyPair('Bob');
    final deviceKey = _key(2);
    final bytes = await priv.serializeKeychain('id-1234', deviceKey);

    await expectLater(
      VctPrivateKey.parseKeychain(bytes, _key(3)),
      throwsA(isA<KeyFileException>()
          .having((e) => e.code, 'code', errWrongKeyPassword)),
    );

    // Flip a name byte -> header AAD changes -> authentication fails.
    final badName = Uint8List.fromList(bytes);
    badName[8 + 4] ^= 0x01;
    await expectLater(
      VctPrivateKey.parseKeychain(badName, deviceKey),
      throwsA(isA<KeyFileException>()),
    );

    // Flip a ciphertext byte -> authentication fails.
    final badCt = Uint8List.fromList(bytes);
    badCt[badCt.length - 20] ^= 0x01;
    await expectLater(
      VctPrivateKey.parseKeychain(badCt, deviceKey),
      throwsA(isA<KeyFileException>()
          .having((e) => e.code, 'code', errWrongKeyPassword)),
    );

    // Truncated container is rejected.
    await expectLater(
      VctPrivateKey.parseKeychain(
          Uint8List.fromList(bytes.sublist(0, bytes.length - 1)), deviceKey),
      throwsA(isA<KeyFileException>()
          .having((e) => e.code, 'code', errBadKeyFile)),
    );

    // The password path must not silently accept a keychain container.
    await expectLater(
      VctPrivateKey.parseWrapped(bytes, 'some-password'),
      throwsA(isA<KeyFileException>()
          .having((e) => e.code, 'code', errUnsupportedKeyParams)),
    );
  });

  test('keychain container validates id/name bounds', () async {
    final (_, priv) = generateKeyPair('Carol');
    final deviceKey = _key(4);
    await expectLater(
      priv.serializeKeychain('', deviceKey),
      throwsA(isA<KeyFileException>()),
    );
    await expectLater(
      priv.serializeKeychain('x' * 65, deviceKey),
      throwsA(isA<KeyFileException>()),
    );
    await expectLater(
      priv.serializeKeychain('ok', Uint8List(16)),
      throwsA(isA<KeyFileException>()),
    );
  });
}
