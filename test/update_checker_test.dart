import 'package:flutter_test/flutter_test.dart';
import 'package:vctcrypt/utils/update_checker.dart';

/// v2.7.9 (audit AB-07): the previous rounds added substantial update-check
/// logic (checksum parsing from the release body, mirror allow-list, Markdown
/// cleanup, version comparison) with no tests. These are VM-safe pure
/// functions, so they gate CI.
void main() {
  group('parseChecksumsForTest', () {
    test('reads the embedded <!--SHA256SUMS ... --> block', () {
      final h1 = 'a' * 64;
      final h2 = 'b' * 64;
      final body = 'notes\n\n<!--SHA256SUMS\n'
          '$h1  VCTCrypt-Windows-x64.zip\n'
          '$h2  VCTCrypt-Android.apk\n-->\n';
      final m = UpdateChecker.parseChecksumsForTest(body);
      expect(m['VCTCrypt-Windows-x64.zip'], h1);
      expect(m['VCTCrypt-Android.apk'], h2);
    });

    test('returns empty when the block is absent or malformed', () {
      expect(UpdateChecker.parseChecksumsForTest('no block here'), isEmpty);
      expect(
          UpdateChecker.parseChecksumsForTest('<!--SHA256SUMS\nnotahash x\n'),
          isEmpty);
    });
  });

  group('isAllowedMirrorForTest (AB-02)', () {
    const ok =
        'https://gh.dpik.top/https://github.com/Tommyaaaa/vctcrypt/releases/download/v2.7.9/VCTCrypt-Windows-x64.zip';
    test('accepts the exact mirror form we build', () {
      expect(UpdateChecker.isAllowedMirrorForTest(ok), isTrue);
    });
    test('rejects prefix-injection and traversal bypasses', () {
      expect(
          UpdateChecker.isAllowedMirrorForTest(
              'https://gh.dpik.top/attacker/github.com/Tommyaaaa/vctcrypt/releases/download/evil.exe'),
          isFalse);
      expect(
          UpdateChecker.isAllowedMirrorForTest(
              'https://gh.dpik.top/https://evil.example/x/../github.com/Tommyaaaa/vctcrypt/releases/download/evil.exe'),
          isFalse);
      expect(
          UpdateChecker.isAllowedMirrorForTest(
              'https://gh.dpik.top/https://github.com/Tommyaaaa/vctcrypt/releases/download/../evil'),
          isFalse);
    });
    test('rejects wrong scheme / host / port', () {
      expect(
          UpdateChecker.isAllowedMirrorForTest(
              'http://gh.dpik.top/https://github.com/Tommyaaaa/vctcrypt/releases/download/x'),
          isFalse);
      expect(
          UpdateChecker.isAllowedMirrorForTest(
              'https://evil.com/https://github.com/Tommyaaaa/vctcrypt/releases/download/x'),
          isFalse);
      expect(
          UpdateChecker.isAllowedMirrorForTest(
              'https://gh.dpik.top:8443/https://github.com/Tommyaaaa/vctcrypt/releases/download/x'),
          isFalse);
    });
    test('rejects null', () {
      expect(UpdateChecker.isAllowedMirrorForTest(null), isFalse);
    });
  });

  group('isAllowedAssetForTest (AA-05)', () {
    test('accepts a normal release download URL', () {
      expect(
          UpdateChecker.isAllowedAssetForTest(
              'https://github.com/Tommyaaaa/vctcrypt/releases/download/v2.7.9/VCTCrypt-Windows-x64.zip'),
          isTrue);
    });
    test('rejects traversal and foreign hosts', () {
      expect(
          UpdateChecker.isAllowedAssetForTest(
              'https://github.com/Tommyaaaa/vctcrypt/releases/../../evil'),
          isFalse);
      expect(
          UpdateChecker.isAllowedAssetForTest(
              'https://evil.com/Tommyaaaa/vctcrypt/releases/download/x'),
          isFalse);
    });
  });

  group('cleanMarkdownForTest (AB-08)', () {
    test('drops table rows and heading markers', () {
      const body = '### Title\n| Platform | File |\n| --- | --- |\n'
          '| Windows | x.zip |';
      final out = UpdateChecker.cleanMarkdownForTest(body);
      expect(out.contains('|'), isFalse);
      expect(out.contains('###'), isFalse);
      expect(out.contains('Title'), isTrue);
    });
  });

  group('isNewer', () {
    test('compares numerically and orders pre-releases before releases', () {
      expect(UpdateChecker.isNewer('v2.8.0', 'v2.7.9'), isTrue);
      expect(UpdateChecker.isNewer('v2.7.9', 'v2.7.9'), isFalse);
      expect(UpdateChecker.isNewer('v2.7.9-rc1', 'v2.7.9'), isFalse);
      expect(UpdateChecker.isNewer('release 9.9.9', 'v2.7.9'), isFalse);
    });
  });
}
