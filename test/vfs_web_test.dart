@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:vctcrypt/platform/vfs.dart';

/// v2.7.1 (audit N-03): the browser filesystem is an in-memory map with a
/// localStorage mirror for key files, so it needs its own round-trip test.
/// Run with:
///   flutter test --platform chrome test/vfs_web_test.dart
void main() {
  test('key files survive write/list/read/delete', () async {
    final dir = await keysDirectory();
    final pub = '$dir/browser-roundtrip.vctpub';
    final key = '$dir/browser-roundtrip.vctkey';
    final pubBytes = List<int>.generate(64, (i) => i);
    final keyBytes = List<int>.generate(128, (i) => 255 - i);

    writeBytes(pub, pubBytes);
    writeBytes(key, keyBytes);

    expect(existsAt(pub), isTrue);
    expect(existsAt(key), isTrue);
    final listed = listKeyFiles(dir);
    expect(listed, contains(pub));
    expect(listed, contains(key));
    expect(readBytes(pub), pubBytes);
    expect(readBytes(key), keyBytes);

    deleteAt(pub);
    deleteAt(key);
    expect(existsAt(pub), isFalse);
    expect(existsAt(key), isFalse);
    expect(listKeyFiles(dir), isNot(contains(pub)));
  });

  test('samePath is case-sensitive on the web store (Z-12)', () {
    // The in-memory store is a case-sensitive map, so the guard must match.
    expect(samePath('Foo', 'foo'), isFalse);
    expect(samePath('note.txt', 'note.txt'), isTrue);
    // Trailing dot/space is still normalised away.
    expect(samePath('note.txt', 'note.txt. '), isTrue);
  });

  test('listing ignores non-key files', () async {
    final dir = await keysDirectory();
    final other = '$dir/browser-roundtrip.txt';
    writeBytes(other, [1, 2, 3]);
    expect(listKeyFiles(dir), isNot(contains(other)));
    deleteAt(other);
  });

  test('clearPersistedKeys turns the persistence flag off (AH-01)', () async {
    setKeyPersistenceEnabled(true);
    final dir = await keysDirectory();
    final p = '$dir/ah01.vctkey';
    writeBytes(p, [9, 8, 7]);
    expect(keyPersistenceEnabled, isTrue);
    expect(persistedKeyCount, greaterThan(0));
    clearPersistedKeys();
    expect(persistedKeyCount, 0);
    expect(keyPersistenceEnabled, isFalse);
    deleteAt(p);
  });
}
