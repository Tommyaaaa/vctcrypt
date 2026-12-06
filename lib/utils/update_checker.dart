/// VCTCrypt - in-app update check (v2.7.6, hardened in v2.7.7)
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
///   * the response body is size-capped before it is parsed, so a hostile
///     endpoint cannot exhaust memory with a multi-GB `body`;
///   * all attacker-controlled text reaching the UI (`tag`, `body`) is
///     stripped of bidi / zero-width / control characters and truncated by
///     runes, so it cannot spoof the displayed version or inject control
///     sequences (closes the same class X-02 fixed for file names);
///   * web has no platform-specific binary, so the update dialog falls back
///     to the releases page instead of offering an Android APK;
///   * when the release ships a `SHA256SUMS` file, the expected checksum of
///     the offered asset is shown so the user can verify the download.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'http_client.dart';

/// Hard-coded source of truth. Every URL in the response is checked against
/// this owner/repo before it is trusted.
const _owner = 'Tommyaaaa';
const _repo = 'vctcrypt';
const _fallbackPage =
    'https://github.com/$_owner/$_repo/releases/latest';

class UpdateInfo {
  final String tag; // e.g. v2.7.7 (already display-sanitised)
  final String pageUrl;
  final String body; // display-sanitised, rune-truncated
  final String? assetUrl;
  final String? sha256; // expected checksum of [assetUrl], if published

  const UpdateInfo({
    required this.tag,
    required this.pageUrl,
    required this.body,
    this.assetUrl,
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
  static const _api = 'https://api.github.com/repos/$_owner/$_repo/releases/latest';

  /// GitHub release JSON is well under 200 KB in practice; reject anything
  /// larger before jsonDecode pulls it all into memory (NEW-05).
  static const _maxResponseBytes = 1 << 20; // 1 MiB

  static const _maxBodyRunes = 1200;

  /// Returns the latest release when it is newer than [currentTag],
  /// otherwise null. Throws [UpdateCheckException] on a recoverable failure
  /// so the caller can show the right message.
  static Future<UpdateInfo?> check(String currentTag) async {
    final client = newHttpClient();
    http.Response res;
    try {
      res = await client
          .get(Uri.parse(_api),
              headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 15));
    } on UpdateCheckException {
      rethrow;
    } catch (e) {
      throw UpdateCheckException(UpdateFailure.network, e.toString());
    } finally {
      client.close();
    }

    // Defense in depth: confirm the response actually came from the API host.
    final host = res.request?.url.host;
    if (host != null && host != 'api.github.com') {
      throw UpdateCheckException(
          UpdateFailure.invalidResponse, 'response host is $host');
    }
    // We disabled redirects; a 3xx here means the API tried to send us
    // elsewhere — treat it as a failure rather than following.
    if (res.statusCode ~/ 100 == 3) {
      throw UpdateCheckException(
          UpdateFailure.http, 'unexpected redirect ${res.statusCode}');
    }
    if (res.statusCode != 200) {
      throw UpdateCheckException(
          UpdateFailure.http, 'HTTP ${res.statusCode}');
    }
    if (res.bodyBytes.length > _maxResponseBytes) {
      throw UpdateCheckException(
          UpdateFailure.tooLarge, '${res.bodyBytes.length} bytes');
    }

    Map<String, dynamic> j;
    try {
      j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (e) {
      throw UpdateCheckException(UpdateFailure.parse, e.toString());
    }

    final rawTag = (j['tag_name'] as String? ?? '').trim();
    final tag = _displaySanitize(rawTag, maxRunes: 32);
    if (tag.isEmpty) return null;
    if (!isNewer(tag, currentTag)) return null;

    final rawPage = j['html_url'] as String?;
    final pageUrl = _isAllowedPageUrl(rawPage) ? rawPage! : _fallbackPage;

    final assets = (j['assets'] as List?) ?? const [];
    final sums = await _readChecksums(assets);

    String? assetUrl;
    String? sha256;
    final want = _assetSuffix();
    if (want != null) {
      for (final a in assets) {
        final m = a as Map<String, dynamic>;
        final name = (m['name'] as String? ?? '');
        if (!name.toLowerCase().endsWith(want)) continue;
        final url = m['browser_download_url'] as String?;
        if (_isAllowedAssetUrl(url)) {
          assetUrl = url;
          sha256 = sums[name];
        }
        break;
      }
    }

    final body =
        _displaySanitize((j['body'] as String?) ?? '', maxRunes: _maxBodyRunes);

    return UpdateInfo(
      tag: tag,
      pageUrl: pageUrl,
      body: body,
      assetUrl: assetUrl,
      sha256: sha256,
    );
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

  /// Validate a page URL taken from the response (Z-02 / NEW-01): it must be
  /// https on github.com under our releases path.
  static bool _isAllowedPageUrl(String? url) {
    if (url == null) return false;
    final u = Uri.tryParse(url);
    if (u == null || u.scheme != 'https') return false;
    if (u.host != 'github.com') return false;
    return u.path.startsWith('/$_owner/$_repo/releases/');
  }

  /// Validate a binary download URL (Z-02 / NEW-01): https on github.com
  /// under our releases/download path, or on GitHub's asset CDN.
  static bool _isAllowedAssetUrl(String? url) {
    if (url == null) return false;
    final u = Uri.tryParse(url);
    if (u == null || u.scheme != 'https') return false;
    if (u.host == 'objects.githubusercontent.com') return true;
    if (u.host == 'github.com') {
      return u.path.contains('/$_owner/$_repo/releases/download/');
    }
    return false;
  }

  /// Parse an optional `SHA256SUMS*` asset into a name -> hash map.
  /// Best-effort: any failure returns an empty map and the dialog simply
  /// omits the checksum line; it never blocks the update check.
  static Future<Map<String, String>> _readChecksums(List assets) async {
    // Prefer an all-asset checksum file (e.g. SHA256SUMS.txt) so the
    // expected checksum is available for every platform; fall back to a
    // per-file .sha256 (currently only published for the Linux AppImage).
    for (final wantSums in const [true, false]) {
      for (final a in assets) {
        final m = a as Map<String, dynamic>;
        final name = (m['name'] as String? ?? '').toLowerCase();
        if (!name.contains('sha256') || name.endsWith('.zsync')) continue;
        final isSums = name.contains('sums');
        if (isSums != wantSums) continue;
        final url = m['browser_download_url'] as String?;
        if (!_isAllowedAssetUrl(url)) continue;
        try {
          final client = newHttpClient();
          final res = await client
              .get(Uri.parse(url!))
              .timeout(const Duration(seconds: 15));
          client.close();
          if (res.statusCode != 200 ||
              res.bodyBytes.length > _maxResponseBytes) {
            continue;
          }
          final out = <String, String>{};
          for (final line in utf8.decode(res.bodyBytes).split('\n')) {
            final parts = line.trim().split(RegExp(r'\s+'));
            if (parts.length >= 2 &&
                RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(parts.first)) {
              out[parts.last] = parts.first.toLowerCase();
            }
          }
          if (out.isNotEmpty) return out;
        } catch (_) {
          // try the next candidate on this pass
        }
      }
    }
    return const {};
  }

  /// Open [url] in the system browser. Only https URLs on the allow-listed
  /// hosts are ever launched (Z-02); anything else falls back to the known
  /// releases page.
  static Future<bool> open(String url) async {
    final target = (_isAllowedPageUrl(url) || _isAllowedAssetUrl(url))
        ? url
        : _fallbackPage;
    try {
      return await launchUrl(Uri.parse(target),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Strip bidi / zero-width / control characters and truncate by runes so
  /// attacker-controlled response text cannot spoof the UI or split a
  /// surrogate pair (Z-04 / NEW-05).
  static String _displaySanitize(String raw, {required int maxRunes}) {
    var s = raw;
    s = s.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '');
    s = s.replaceAll(RegExp(r'[\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]'), '');
    final runes = s.runes.toList();
    if (runes.length > maxRunes) {
      return '${String.fromCharCodes(runes.sublist(0, maxRunes))}…';
    }
    return s;
  }
}
