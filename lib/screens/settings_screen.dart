/// VCTCrypt - Settings Screen
/// Language, Theme, Security, Usage Statistics, Other
///
/// v2.0.0: the old inline "About" card was replaced by the "Other"
/// section - About / Donate / Policies & Terms / Changelog each open
/// a dedicated screen.

import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../main.dart';
import '../utils/usage_stats.dart';
import '../utils/update_checker.dart';
import '../widgets/expressive.dart';
import '../widgets/onboarding.dart';
import 'about_screen.dart';
import 'changelog_screen.dart';
import 'donate_screen.dart';
import 'hash_screen.dart';
import 'help_screen.dart';
import 'policy_screen.dart';

class SettingsScreen extends StatelessWidget {
  final AppStrings strings;

  const SettingsScreen({super.key, required this.strings});

  @override
  Widget build(BuildContext context) {
    final appState = VCTCryptApp.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(strings.settingsTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ---- Language ----
                _SectionHeader(
                  icon: Icons.language,
                  title: strings.languageSection,
                ),
                const SizedBox(height: 12),
                // v3.0.4: M3E vertical button group (language is a vertical
                // selector: every language name reads in full, with a code
                // badge and a primary-filled stadium pill for the selection).
                ExpressiveVerticalButtonGroup<AppLanguage>(
                  options: [
                    for (final lang in AppLanguage.values)
                      ExpressiveGroupOption<AppLanguage>(
                        value: lang,
                        label: lang.displayName,
                        icon: Icons.translate,
                        badge: lang.code.toUpperCase(),
                      ),
                  ],
                  selected: appState.lang,
                  onSelected: (lang) => appState.changeLanguage(lang),
                ),
                const SizedBox(height: 32),

                // ---- Theme ----
                _SectionHeader(
                  icon: Icons.palette_outlined,
                  title: strings.themeSection,
                ),
                const SizedBox(height: 12),
                // v3.0.4: M3E horizontal standard button group - separate
                // surface-container-high toggle pills with a primary-filled
                // stadium selection (icon above label).
                ExpressiveButtonGroup<int>(
                  options: [
                    ExpressiveGroupOption(
                      value: 0,
                      icon: Icons.light_mode_outlined,
                      label: strings.themeLight,
                    ),
                    ExpressiveGroupOption(
                      value: 1,
                      icon: Icons.dark_mode_outlined,
                      label: strings.themeDark,
                    ),
                    ExpressiveGroupOption(
                      value: 2,
                      icon: Icons.auto_mode,
                      label: strings.themeSystem,
                    ),
                  ],
                  selected: appState.themeIndex,
                  onSelected: (i) => appState.changeTheme(i),
                ),
                const SizedBox(height: 16),
                // v1.3.0: accent (seed) color picker
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.colorize,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              strings.accentColorLabel,
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.accentColorHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final c in _kSeedColors)
                              _SeedSwatch(
                                color: c,
                                selected: (appState.seedColor ?? _defaultSeed)
                                        .value ==
                                    c.value,
                                onTap: (_) => appState.setSeedColor(c),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // ---- Security / Auto-lock (v1.1.0) ----
                _SectionHeader(
                  icon: Icons.security,
                  title: strings.securitySection,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              strings.autoLockLabel,
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.autoLockHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ExpressiveChoiceGroup<int>(
                          options: [
                            for (final minutes in const [-1, 1, 5, 10, 30])
                              ExpressiveGroupOption(
                                value: minutes,
                                label: minutes < 0
                                    ? strings.autoLockOff
                                    : strings.autoLockMinutes(minutes),
                                icon: minutes < 0
                                    ? Icons.timer_off_outlined
                                    : Icons.timer_outlined,
                              ),
                          ],
                          selected: appState.autoLockMinutes,
                          onSelected: (minutes) =>
                              appState.setAutoLockMinutes(minutes),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // ---- Usage statistics (v1.2.0) ----
                _SectionHeader(
                  icon: Icons.bar_chart,
                  title: strings.statsSection,
                ),
                const SizedBox(height: 12),
                _StatsCard(strings: strings),
                const SizedBox(height: 32),

                // ---- Personalization (v1.3.0) ----
                _SectionHeader(
                  icon: Icons.tune,
                  title: strings.behaviorSection,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.start,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              strings.startPageLabel,
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.startPageHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ExpressiveChoiceGroup<int>(
                          options: [
                            // v1.6.0: five tabs, including Keys.
                            for (final (i, label) in <(int, String)>[
                              (0, strings.navEncrypt),
                              (1, strings.navDecrypt),
                              (2, strings.navKeys),
                              (3, strings.navNotes),
                              (4, strings.navSettings),
                            ])
                              ExpressiveGroupOption(value: i, label: label),
                          ],
                          selected: appState.startTab,
                          onSelected: (i) => appState.setStartTab(i),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.content_paste,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              strings.clipboardClearLabel,
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.clipboardClearHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ExpressiveChoiceGroup<int>(
                          options: [
                            for (final seconds in const [-1, 15, 30, 60])
                              ExpressiveGroupOption(
                                value: seconds,
                                label: seconds < 0
                                    ? strings.autoLockOff
                                    : strings.clipSeconds(seconds),
                                icon: seconds < 0
                                    ? Icons.content_paste_off_outlined
                                    : Icons.content_paste_outlined,
                              ),
                          ],
                          selected: appState.clipboardClearSeconds,
                          onSelected: (seconds) =>
                              appState.setClipboardClearSeconds(seconds),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // ---- Guide & help (v1.3.0) ----
                _SectionHeader(
                  icon: Icons.school,
                  title: strings.guideSection,
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.replay,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(strings.showOnboardingBtn),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => showOnboarding(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.menu_book_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(strings.helpTitle),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const HelpScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // ---- Other (v2.0.0: About / Donate / Policies / Changelog) ----
                _SectionHeader(
                  icon: Icons.more_horiz,
                  title: strings.otherSection,
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      // 0. Checksum / Hash (v2.3.0)
                      ListTile(
                        leading: Icon(
                          Icons.fingerprint,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(strings.hashEntry),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const HashScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      // 1. About
                      ListTile(
                        leading: Icon(
                          Icons.info_outline,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(strings.aboutEntry),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const AboutScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      // 2. Donate
                      ListTile(
                        leading: Icon(
                          Icons.favorite_outline,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(strings.donateEntry),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const DonateScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      // 3. Policies & terms
                      ListTile(
                        leading: Icon(
                          Icons.policy_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(strings.policyEntry),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const PolicyScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      // 4. Changelog
                      ListTile(
                        leading: Icon(
                          Icons.history,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(strings.changelogEntry),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ChangelogScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      // 5. In-app update check (v2.7.6)
                      _UpdateTile(strings: strings),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, size: 20, color: scheme.onSecondaryContainer),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

/// v1.3.0: selectable accent (seed) colors. v3.0.1: ocean blue default.
const Color _defaultSeed = Color(0xFF0277BD);
const List<Color> _kSeedColors = [
  Color(0xFF0277BD), // ocean blue (default)
  Color(0xFF00695C), // teal
  Color(0xFF2E7D32), // green
  Color(0xFF283593), // indigo
  Color(0xFFE65100), // orange
  Color(0xFF6D4C41), // cocoa
  Color(0xFFAD1457), // rose
  Color(0xFF455A64), // slate
];

/// v1.3.0: one circular color swatch in the accent color picker.
class _SeedSwatch extends StatelessWidget {
  final Color color;
  final bool selected;
  final ValueChanged<Color> onTap;

  const _SeedSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedScale(
        scale: selected ? 1.06 : 1.0,
        duration: expressiveFast,
        curve: expressiveDecelerate,
        child: InkWell(
          onTap: () => onTap(color),
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: expressiveFast,
            curve: expressiveDecelerate,
            width: 50,
            height: 50,
            padding: EdgeInsets.all(selected ? 4 : 6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? scheme.primary : Colors.transparent,
                width: selected ? 2.5 : 1,
              ),
              color: selected
                  ? scheme.primaryContainer.withOpacity(0.45)
                  : Colors.transparent,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? scheme.surface
                      : scheme.outlineVariant.withOpacity(0.7),
                  width: selected ? 2 : 1,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check_rounded,
                      color: Colors.white, size: 20)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// v2.7.6: explicit, user-initiated update check. Nothing runs in the
/// background; the only network call is a single GET to the public
/// GitHub Releases API (see update_checker.dart).
class _UpdateTile extends StatefulWidget {
  final AppStrings strings;

  const _UpdateTile({required this.strings});

  @override
  State<_UpdateTile> createState() => _UpdateTileState();
}

class _UpdateTileState extends State<_UpdateTile> {
  bool _busy = false;

  Future<void> _check() async {
    if (_busy) return;
    setState(() => _busy = true);
    final s = widget.strings;
    try {
      final info = await UpdateChecker.check(s.appVersion);
      if (!mounted) return;
      if (info == null) {
        _info(s.updateUpToDate);
        return;
      }
      // 0 = later, 1 = GitHub / releases page, 2 = gh.dpik.top mirror.
      // AB-01: only offer the third-party mirror when we can also show a
      // SHA-256 to verify against — never send users to a mirror blind.
      final hasMirror =
          info.mirrorUrl != null && (info.sha256 ?? '').isNotEmpty;
      final choice = await showDialog<int>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.system_update),
          title: Text(s.updateAvailableTitle),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(s.updateAvailableBody(info.tag, s.appVersion)),
                if (info.body.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    info.body,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
                if ((info.sha256 ?? '').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    s.updateSha256Label,
                    style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  SelectableText(
                    info.sha256!,
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                  ),
                ],
                if (hasMirror) ...[
                  const SizedBox(height: 12),
                  Text(
                    s.updateMirrorHint,
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(0),
              child: Text(s.updateLater),
            ),
            if (hasMirror)
              TextButton.icon(
                onPressed: () => Navigator.of(ctx).pop(2),
                icon: const Icon(Icons.cloud_download_outlined),
                label: Text(s.updateMirror),
              ),
            FilledButton.icon(
              onPressed: () => Navigator.of(ctx).pop(1),
              icon: const Icon(Icons.download_outlined),
              label: Text(s.updateDownload),
            ),
          ],
        ),
      );
      if (choice == 1) {
        await UpdateChecker.open(info.assetUrl ?? info.pageUrl);
      } else if (choice == 2 && info.mirrorUrl != null) {
        await UpdateChecker.open(info.mirrorUrl!);
      }
    } on UpdateCheckException catch (e) {
      if (!mounted) return;
      switch (e.failure) {
        case UpdateFailure.network:
          _info(s.updateFailNetwork);
          break;
        case UpdateFailure.http:
          _info(s.updateFailHttp);
          break;
        case UpdateFailure.parse:
        case UpdateFailure.tooLarge:
        case UpdateFailure.invalidResponse:
          _info(s.updateFailParse);
          break;
      }
    } catch (_) {
      if (mounted) _info(s.updateFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _info(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(
        Icons.system_update_alt,
        color: theme.colorScheme.primary,
      ),
      title: Text(s.updateEntry),
      subtitle: Text(s.updatePrivacy),
      trailing: _busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.refresh),
      onTap: _busy ? null : _check,
    );
  }
}

/// v1.2.0: local usage statistics card. Loads counters from
/// SharedPreferences and renders them with a reset action.
class _StatsCard extends StatefulWidget {
  final AppStrings strings;

  const _StatsCard({required this.strings});

  @override
  State<_StatsCard> createState() => _StatsCardState();
}

class _StatsCardState extends State<_StatsCard> {
  UsageStats? _stats;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final stats = await UsageStats.load();
    if (mounted) setState(() => _stats = stats);
  }

  Future<void> _confirmReset() async {
    final theme = Theme.of(context);
    final strings = widget.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.statsResetConfirmTitle),
        content: Text(strings.statsResetConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.statsReset),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await UsageStats.reset();
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = widget.strings;
    final stats = _stats;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (stats == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (stats.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  strings.statsEmpty,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else ...[
              _StatRow(
                icon: Icons.lock,
                label: strings.statsEncrypted,
                value: '${stats.filesEncrypted}',
              ),
              _StatRow(
                icon: Icons.lock_open,
                label: strings.statsDecrypted,
                value: '${stats.filesDecrypted}',
              ),
              _StatRow(
                icon: Icons.cloud_upload_outlined,
                label: strings.statsDataEnc,
                value:
                    UsageStats.formatBytes(stats.bytesEncrypted, strings.bytes),
              ),
              _StatRow(
                icon: Icons.cloud_download_outlined,
                label: strings.statsDataDec,
                value:
                    UsageStats.formatBytes(stats.bytesDecrypted, strings.bytes),
              ),
              // v2.5.0 (H3) hid the decoy / duress / shred counters because
              // showing them handed an observer exactly the fact deniability
              // is supposed to hide. v2.7.1 (audit N-01) removed the counters
              // themselves - they were write-only, and on the web they lived
              // in readable localStorage.
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _confirmReset,
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: Text(strings.statsReset),
                ),
              ),
            ],
            const Divider(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.privacy_tip_outlined,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    strings.statsPrivacyNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One label/value row inside the statistics card.
class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = highlight ? theme.colorScheme.error : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: color ?? theme.colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
