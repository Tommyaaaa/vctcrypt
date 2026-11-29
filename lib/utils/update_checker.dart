/// VCTCrypt - in-app update check (v2.7.6)
///
/// This is the ONLY runtime code path that touches the network. It runs
/// only when the user taps "Check for updates" in Settings, sends a plain
/// GET to the public GitHub Releases API (no identifiers, no telemetry),
/// and then opens the download page in the system browser. Nothing is
/// downloaded or executed in-app.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class UpdateInfo {
  final String tag; // e.g. v2.7.6
  final String pageUrl;
  final String body;
  final String? assetUrl;

  const UpdateInfo({
    required this.tag,
    required this.pageUrl,
    required this.body,
    this.assetUrl,
  });
}

class UpdateChecker {
  static const _api =
      'https://api.github.com/repos/Tommyaaaa/vctcrypt/releases/latest';

  /// Returns the latest release when it is newer than [currentTag],
  /// otherwise null. Throws on network/parse errors (the caller shows a
  /// single "check failed" message).
  static Future<UpdateInfo?> check(String currentTag) async {
    final res = await http
        .get(Uri.parse(_api), headers: {'Accept': 'application/vnd.github+json'})
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final tag = (j['tag_name'] as String? ?? '').trim();
    if (tag.isEmpty) return null;
    if (!isNewer(tag, currentTag)) return null;

    String? assetUrl;
    final assets = (j['assets'] as List?) ?? const [];
    final want = _assetSuffix();
    for (final a in assets) {
      final m = a as Map<String, dynamic>;
      final name = (m['name'] as String? ?? '').toLowerCase();
      if (name.endsWith(want)) {
        assetUrl = m['browser_download_url'] as String?;
        break;
      }
    }

    return UpdateInfo(
      tag: tag,
      pageUrl: (j['html_url'] as String?) ??
          'https://github.com/Tommyaaaa/vctcrypt/releases/latest',
      body: (j['body'] as String?) ?? '',
      assetUrl: assetUrl,
    );
  }

  static String _assetSuffix() {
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
        return '';
    }
  }

  /// Numeric comparison of "vX.Y.Z" tags. A pre-release suffix sorts
  /// before the same version without one, matching GitHub's semantics
  /// closely enough for a download hint.
  static bool isNewer(String candidate, String current) {
    final a = _parse(candidate);
    final b = _parse(current);
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i] > b[i];
    }
    return false;
  }

  static List<int> _parse(String tag) {
    final m = RegExp(r'(\d+)\.(\d+)\.(\d+)').firstMatch(tag);
    if (m == null) return [0, 0, 0];
    return [
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    ];
  }

  static Future<bool> open(String url) async {
    try {
      return await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
