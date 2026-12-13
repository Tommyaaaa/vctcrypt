/// VCTCrypt - in-app update check (v2.7.6, hardened in v2.7.7 / v2.7.8)
///
/// This is the ONLY runtime code path that touches the network. It runs
/// only when the user taps "Check for updates" in Settings, sends a plain
/// GET to the public GitHub Releases API (no identifiers, no telemetry),
/// and then opens the download page in the system browser. Nothing is
/// downloaded or executed in-app.
///
/// v2.7.7 hardening (audit Z-01/02/03/07/08, findings NEW-01/05):
///   * redirects are disabled on native and gated by CSP on the web, so a
///     3xx from api.github.com cannot hand the response off to another host;
///   * every URL taken from the response (`html_url`, `browser_download_url`)
///     is validated against an allow-list of schemes/hosts/repo paths before
///     it is shown or opened — a poisoned field cannot redirect the user to
///     an arbitrary "update";
///   * all attacker-controlled text reaching the UI (`tag`, `body`) is
///     stripped of bidi / zero-width / control characters and truncated by
///     runes, so it cannot spoof the displayed version or inject control
///     sequences (closes the same class X-02 fixed for file names);
///   * web has no platform-specific binary, so the update dialog falls back
///     to the releases page instead of offering an Android APK.
///
/// v2.7.8 hardening (audit AA-01/02/03/04/05/06):
///   * the expected SHA-256 is now parsed from the release BODY (CI embeds a
///     `<!--SHA256SUMS ... -->` block). v2.7.7 fetched a separate
///     SHA256SUMS.txt asset, but that request was blocked everywhere: native
///     had redirects disabled (GitHub answers with a 302 to its CDN), web CSP
///     only allows api.github.com, and the CDN host was not on the allow-list.
///     Reading it from the body the app already fetched makes the checksum
///     display actually work on every platform, needs NO extra request (so
///     the "one GET to api.github.com" privacy promise is true again), and
///     drops the second HTTP client entirely (AA-01/02/04);
///   * the response is read as a size-capped stream instead of buffering the
///     whole `bodyBytes` first, so the 1 MiB ceiling truly bounds memory
///     (AA-06);
///   * display sanitisation preserves `\n` / `\t`, so multi-line release
///     notes no longer collapse onto one line (AA-03);
///   * allow-list checks normalise the path (`..` cannot escape the prefix)
///     and use `startsWith` on the resolved path (AA-05).
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'http_client.dart';

/// Hard-coded source of truth. Every URL in the response is checked against
/// this owner/repo before it is trusted.
const _owner = 'Tommyaaaa';
const _repo = 'vctcrypt';
const _fallbackPage = 'https://github.com/$_owner/$_repo/releases/latest';

/// GitHub release-download accelerator. A downloadable asset reached through
/// `https://gh.dpik.top/<full github url>` is proxied by the mirror; the app
/// itself never contacts it — the user's browser does, only when the "mirror"
/// button is chosen.
const _mirrorHost = 'gh.dpik.top';

class UpdateInfo {
  final String tag; // e.g. v2.8.0 (already display-sanitised)
  final String pageUrl;
  final String body; // display-sanitised, rune-truncated
  final String? assetUrl; // canonical github.com download URL
  final String? mirrorUrl; // same asset via the gh.dpik.top mirror
  final String? sha256; // expected checksum of [assetUrl], if published

  const UpdateInfo({
    required this.tag,
    required this.pageUrl,
    required this.body,
    this.assetUrl,
    this.mirrorUrl,
    this.sha256,
  });
}

/// Why [UpdateChecker.check] failed. The UI maps these to a short message;
/// collapsing every failure into one string was audit Z-07.
enum UpdateFailure {
  http, // non-200 (incl. 403 / 404 / 3xx treated as error)
  network, // connection / timeout / TLS
  parse, // not valid JSON or missing expected fields
  tooLarge, // response exceeded the size cap
  invalidResponse, // a URL field failed the allow-list
}

class UpdateCheckException implements Exception {
  final UpdateFailure failure;
  final String details;
  const UpdateCheckException(this.failure, this.details);
  @override
  String toString() => 'UpdateCheckException($failure): $details';
}

class UpdateChecker {
  static const _api =
      'https://api.github.com/repos/$_owner/$_repo/releases/latest';

  /// GitHub release JSON is well under 200 KB in practice; reject anything
  /// larger while streaming, before jsonDecode can pull it all into memory
  /// (AA-06).
  static const _maxResponseBytes = 1 << 20; // 1 MiB

  static const _maxBodyRunes = 1200;

  /// Returns the latest release when it is newer than [currentTag],
  /// otherwise null. Throws [UpdateCheckException] on a recoverable failure
  /// so the caller can show the right message.
  static Future<UpdateInfo?> check(String currentTag) async {
    final client = newHttpClient();
    List<int> bytes;
    int status;
    try {
      final req = http.Request('GET', Uri.parse(_api))
        ..headers['Accept'] = 'application/vnd.github+json';
      final streamed =
          await client.send(req).timeout(const Duration(seconds: 15));
      status = streamed.statusCode;
      // Read with a hard byte ceiling AND a whole-response deadline. The
      // deadline wraps the entire collection Future, so a slow "drip" that
      // emits one byte every few seconds cannot keep the check alive forever
      // (AB-03). `Stream.timeout` only restarts per emitted event, so it is
      // deliberately NOT used here.
      bytes = await _readCapped(streamed.stream)
          .timeout(const Duration(seconds: 20));
    } on UpdateCheckException {
      rethrow;
    } catch (e) {
      throw UpdateCheckException(UpdateFailure.network, e.toString());
    } finally {
      client.close();
    }

    // Redirects are disabled on native and CSP-gated on the web, so there is
    // no cross-host hand-off to re-validate here. A 3xx is still treated as a
    // failure rather than followed.
    if (status ~/ 100 == 3) {
      throw UpdateCheckException(
          UpdateFailure.http, 'unexpected redirect $status');
    }
    if (status != 200) {
      throw UpdateCheckException(UpdateFailure.http, 'HTTP $status');
    }

    Map<String, dynamic> j;
    try {
      j = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (e) {
      throw UpdateCheckException(UpdateFailure.parse, e.toString());
    }

    final rawTag = (j['tag_name'] as String? ?? '').trim();
    final tag = _displaySanitize(rawTag, maxRunes: 32);
    if (tag.isEmpty) return null;
    if (!isNewer(tag, currentTag)) return null;

    final rawPage = j['html_url'] as String?;
    final pageUrl = _isAllowedPageUrl(rawPage) ? rawPage! : _fallbackPage;

    final rawBody = (j['body'] as String?) ?? '';
    // CI appends the checksums to the release body, so no second request is
    // needed and the checksum is available on web and native alike (AA-01).
    final sums = _parseChecksumsFromBody(rawBody);

    String? assetUrl;
    String? mirrorUrl;
    String? sha256;
    final want = _assetSuffix();
    if (want != null) {
      final assets = (j['assets'] as List?) ?? const [];
      for (final a in assets) {
        final m = a as Map<String, dynamic>;
        final name = (m['name'] as String? ?? '');
        if (!name.toLowerCase().endsWith(want)) continue;
        final url = m['browser_download_url'] as String?;
        if (_isAllowedAssetUrl(url)) {
          assetUrl = url;
          mirrorUrl = 'https://$_mirrorHost/$url';
          sha256 = sums[name];
        }
        break;
      }
    }

    final body = _displaySanitize(
        _cleanMarkdown(_stripChecksumBlock(rawBody)),
        maxRunes: _maxBodyRunes);

    return UpdateInfo(
      tag: tag,
      pageUrl: pageUrl,
      body: body,
      assetUrl: assetUrl,
      mirrorUrl: mirrorUrl,
      sha256: sha256,
    );
  }

  /// Collect the response stream into a byte list, aborting as soon as it
  /// exceeds the 1 MiB cap (AA-06). The caller wraps the whole Future in a
  /// total deadline so a slow drip cannot hang the check (AB-03).
  static Future<List<int>> _readCapped(Stream<List<int>> stream) async {
    final buf = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      buf.add(chunk);
      if (buf.length > _maxResponseBytes) {
        throw UpdateCheckException(
            UpdateFailure.tooLarge, '${buf.length}+ bytes');
      }
    }
    return buf.takeBytes();
  }

  /// Light Markdown cleanup for the plain `Text` widget that shows notes
  /// (AB-08): drop table rows and strip leading `#` heading markers so the
  /// user does not see raw `| ... |` pipes and `###` in the dialog.
  static String _cleanMarkdown(String s) {
    final out = <String>[];
    for (final line in s.split('\n')) {
      final t = line.trimRight();
      if (RegExp(r'^\s*\|.*\|\s*$').hasMatch(t)) continue; // table row
      out.add(t.replaceFirst(RegExp(r'^#{1,6}\s+'), ''));
    }
    return out.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  /// Platform-specific asset filename suffix. Returns `null` on the web,
  /// which has no downloadable binary of its own — the dialog then opens the
  /// releases page instead of (wrongly) offering an Android APK (Z-01).
  static String? _assetSuffix() {
    if (kIsWeb) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
        return '.zip';
      case TargetPlatform.macOS:
        return '.dmg';
      case TargetPlatform.linux:
        return '.appimage';
      case TargetPlatform.android:
        return '.apk';
      case TargetPlatform.iOS:
        return '.ipa';
      default:
        return null;
    }
  }

  /// Numeric comparison of "vX.Y.Z[-suffix]" tags (Z-03). Anchored so junk
  /// like "release 9.9.9 build" does not parse, and a pre-release suffix
  /// sorts before the same version without one (matching GitHub).
  static bool isNewer(String candidate, String current) {
    final a = _parse(candidate);
    final b = _parse(current);
    if (a == null || b == null) return false;
    for (var i = 0; i < 3; i++) {
      if (a.$1[i] != b.$1[i]) return a.$1[i] > b.$1[i];
    }
    // Same numeric version: a release (no suffix) is newer than a pre-release.
    return b.$2 && !a.$2;
  }

  static (List<int>, bool)? _parse(String tag) {
    final m = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(?:[-+].*)?$').firstMatch(tag);
    if (m == null) return null;
    final prerelease = tag.contains('-');
    return (
      [
        int.parse(m.group(1)!),
        int.parse(m.group(2)!),
        int.parse(m.group(3)!),
      ],
      prerelease
    );
  }

  /// Validate a page URL taken from the response (Z-02 / AA-05): it must be
  /// https on github.com under our releases path, with `..` segments
  /// resolved before the prefix check.
  static bool _isAllowedPageUrl(String? url) {
    if (url == null) return false;
    final u = Uri.tryParse(url);
    if (u == null || u.scheme != 'https' || u.host != 'github.com') {
      return false;
    }
    if (u.hasPort) return false;
    final path = u.normalizePath().path;
    return path.startsWith('/$_owner/$_repo/releases/');
  }

  /// Validate a binary download URL (Z-02 / AA-05): https on github.com under
  /// our releases/download path. The CDN host is intentionally NOT accepted —
  /// the app never fetches assets, only hands this URL to the browser.
  static bool _isAllowedAssetUrl(String? url) {
    if (url == null) return false;
    final u = Uri.tryParse(url);
    if (u == null || u.scheme != 'https' || u.host != 'github.com') {
      return false;
    }
    if (u.hasPort) return false;
    final path = u.normalizePath().path;
    return path.startsWith('/$_owner/$_repo/releases/download/');
  }

  /// Validate a mirror URL (v2.7.8): https on the pinned mirror host, wrapping
  /// our own release-download URL.
  static bool _isAllowedMirrorUrl(String? url) {
    if (url == null) return false;
    final u = Uri.tryParse(url);
    if (u == null || u.scheme != 'https' || u.host != _mirrorHost) {
      return false;
    }
    if (u.hasPort) return false;
    // The mirror path embeds the full URL, so `Uri.path` legitimately looks
    // like "/https://github.com/...". Require an exact PREFIX (not `contains`,
    // which let "gh.dpik.top/attacker/github.com/..." through — AB-02) and
    // reject any ".." traversal in the raw path.
    const prefix = '/https://github.com/$_owner/$_repo/releases/download/';
    if (!u.path.startsWith(prefix)) return false;
    if (u.path.contains('..')) return false;
    return true;
  }

  // --- @visibleForTesting hooks (AB-07: give the new logic real tests) -------

  @visibleForTesting
  static Map<String, String> parseChecksumsForTest(String body) =>
      _parseChecksumsFromBody(body);

  @visibleForTesting
  static bool isAllowedMirrorForTest(String? url) => _isAllowedMirrorUrl(url);

  @visibleForTesting
  static bool isAllowedAssetForTest(String? url) => _isAllowedAssetUrl(url);

  @visibleForTesting
  static String cleanMarkdownForTest(String s) => _cleanMarkdown(s);

  /// Parse the `<!--SHA256SUMS ... -->` block CI embeds in the release body
  /// into a name -> hash map. Best-effort: a missing/odd block yields an
  /// empty map and the dialog simply omits the checksum line.
  static Map<String, String> _parseChecksumsFromBody(String body) {
    const marker = '<!--SHA256SUMS';
    final start = body.indexOf(marker);
    if (start < 0) return const {};
    final end = body.indexOf('-->', start);
    if (end < 0) return const {};
    final block = body.substring(start + marker.length, end);
    final out = <String, String>{};
    for (final line in block.split('\n')) {
      final parts = line.trim().split(RegExp(r'\s+'));
      if (parts.length >= 2 &&
          RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(parts.first)) {
        out[parts.last] = parts.first.toLowerCase();
      }
    }
    return out;
  }

  /// Remove the embedded checksum block from the text shown to the user.
  static String _stripChecksumBlock(String body) {
    const marker = '<!--SHA256SUMS';
    final start = body.indexOf(marker);
    if (start < 0) return body;
    final end = body.indexOf('-->', start);
    if (end < 0) return body;
    return (body.substring(0, start) + body.substring(end + 3)).trimRight();
  }

  /// Open [url] in the system browser. Only https URLs on the allow-listed
  /// hosts (GitHub page / GitHub asset / the pinned mirror) are ever launched
  /// (Z-02 / AA-05); anything else falls back to the known releases page.
  static Future<bool> open(String url) async {
    final ok = _isAllowedPageUrl(url) ||
        _isAllowedAssetUrl(url) ||
        _isAllowedMirrorUrl(url);
    final target = ok ? url : _fallbackPage;
    try {
      return await launchUrl(Uri.parse(target),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Strip bidi / zero-width / control characters and truncate by runes so
  /// attacker-controlled response text cannot spoof the UI or split a
  /// surrogate pair (Z-04 / NEW-05). Newlines and tabs are kept so multi-line
  /// release notes stay readable (AA-03).
  static String _displaySanitize(String raw, {required int maxRunes}) {
    var s = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    // Keep \t (0x09) and \n (0x0a); drop the remaining C0 controls and DEL.
    s = s.replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]'), '');
    s = s.replaceAll(RegExp(r'[\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]'), '');
    final runes = s.runes.toList();
    if (runes.length > maxRunes) {
      return '${String.fromCharCodes(runes.sublist(0, maxRunes))}…';
    }
    return s;
  }
}
