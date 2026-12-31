/// VCTCrypt - Flutter GUI Version
/// Author: Tommy
/// Material Design 3 + Adaptive Layout (mobile & desktop)

import 'dart:async';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, MethodChannel;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'crypto/v5.dart' as v5;
import 'crypto/vct_keys.dart' as keys;
import 'i18n/strings.dart';
import 'platform/vfs.dart' as vfs;
import 'screens/home_screen.dart';
import 'utils/launch_intent.dart';
import 'utils/usage_stats.dart';
import 'widgets/expressive.dart';

/// v3.0.2 (补充-4) / v3.0.3 (AI-05): show a one-time warning per legacy
/// kpar 0x03 private-key container (whose display name is not authenticated).
/// The flag is keyed by the container's SHA-256 so a forged header cannot
/// consume the warning intended for a different, genuine old key.
Future<void> maybeWarnLegacyKeyName(
    BuildContext context, AppStrings strings, Uint8List bytes) async {
  if (!keys.isLegacyKeyNameUnauthenticated(bytes)) return;
  String fp;
  try {
    final digest = await Sha256().hash(bytes);
    fp = digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  } catch (_) {
    return;
  }
  final prefKey = 'legacyKeyWarned.$fp';
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(prefKey) ?? false) return;
  } catch (_) {
    prefs = null;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded),
      title: Text(strings.legacyKeyWarnTitle),
      content: Text(strings.legacyKeyWarnBody),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(strings.dialogOk),
        ),
      ],
    ),
  );
  try {
    await prefs?.setBool(prefKey, true);
  } catch (_) {}
}

/// v3.0.3 (AI-01): warn once when a recipient-key V5 container is opened,
/// because the key path never evaluates the duress tag. Files created by
/// v3.0.2+ cannot combine recipients with duress, but an older container
/// (v3.0.0/v3.0.1) might still carry a duress password that a key holder
/// would bypass. The header does not record whether duress was configured,
/// so any V5 container with recipient slots gets this one-time notice.
Future<void> maybeWarnDuressKeyPath(
    BuildContext context, AppStrings strings, String path) async {
  if (!v5.v5HasRecipientSlots(path)) return;
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('duressKeyPathWarned') ?? false) return;
  } catch (_) {
    prefs = null;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.local_fire_department_outlined),
      title: Text(strings.keyDuressWarnTitle),
      content: Text(strings.keyDuressWarnBody),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(strings.dialogOk),
        ),
      ],
    ),
  );
  try {
    await prefs?.setBool('duressKeyPathWarned', true);
  } catch (_) {}
}

void main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  // v2.1.0: platform crypto acceleration - native PBKDF2 + AES-GCM on
  // Android, native AES-GCM on iOS/macOS, background isolates on
  // desktop. Same algorithms, same outputs (the test suite proves it),
  // but key derivation and bulk encryption no longer run on the UI
  // thread. The browser build has no such plugin, so it keeps the
  // pure-Dart implementations.
  if (!kIsWeb) {
    Cryptography.instance = FlutterCryptography.defaultInstance;
    // v3.0.0: vfs_io is pure Dart now (shared with the CLI); the Flutter
    // app registers the platform directories once here.
    vfs.setDocumentsDirectoryProvider(
        () async => (await getApplicationDocumentsDirectory()).path);
    vfs.setExternalStorageDirectoryProvider(() async {
      final ext = await getExternalStorageDirectories();
      if (ext != null && ext.isNotEmpty) return ext.first.path;
      return (await getApplicationDocumentsDirectory()).path;
    });
  }

  // v3.0.0: launch arguments - CLI / Windows context menu / macOS Quick
  // Action pass a file path (and optionally --decrypt).
  // v3.0.2 (AH-06): support `--` and accept a path that itself starts with
  // `-` (e.g. `-invoice.pdf`) instead of silently ignoring it.
  // v3.0.3 (AI-03): keep `--` as the explicit path separator and still skip
  // unknown `-` options *before* it (e.g. `--unknown /etc/passwd` must not
  // select /etc/passwd); after `--` everything, including `--decrypt`, is a
  // path.
  final launchArgs = parseLaunchArgs(args);
  final launchPath = launchArgs.path;
  final launchDecrypt = launchArgs.decrypt;
  if (launchPath != null) {
    setLaunchIntent(launchPath, decrypt: launchDecrypt);
  }

  // v3.0.0: Android share target - MainActivity copies the shared content
  // URI into cacheDir and hands over its path through this channel.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    const shareChannel = MethodChannel('vctcrypt/share');
    try {
      final shared = await shareChannel.invokeMethod<String>('getSharedFile');
      if (shared != null && shared.isNotEmpty) {
        setLaunchIntent(shared);
      }
      shareChannel.setMethodCallHandler((call) async {
        if (call.method == 'onSharedFile') {
          final p = call.arguments as String?;
          if (p != null && p.isNotEmpty) setLaunchIntent(p);
        }
        return null;
      });
    } catch (_) {}
  }

  final prefs = await SharedPreferences.getInstance();
  // Drop deniability counters written by 2.5.0 - 2.7.0 (see UsageStats).
  await UsageStats.scrubLegacyDeniability(prefs);

  final langCode = prefs.getString('lang') ?? 'en';
  final themeIndex = prefs.getInt('theme') ?? 2; // 0=light, 1=dark, 2=system
  // Auto-lock: minutes of inactivity before clearing entered passwords.
  // -1 = off. Default: 5 minutes.
  final autoLockMinutes = prefs.getInt('autolock') ?? 5;
  // v1.3.0 personalization.
  var seedColorValue = prefs.getInt('seedColor');
  // v3.0.1: the old deep-purple default was retired for ocean blue; migrate
  // stored purple so those users pick up the new default look.
  if (seedColorValue == 0xFF4A148C) {
    seedColorValue = null;
    await prefs.remove('seedColor');
  }
  var startTab = prefs.getInt('startTab') ?? 0;
  // v1.5.0 migration: a Notes tab was inserted at index 2, Settings
  // moved to 3. Remap old stored "2 = Settings" to 3.
  if (startTab == 2 && !prefs.containsKey('startTab.v15')) {
    startTab = 3;
    await prefs.setInt('startTab', 3);
  }
  await prefs.setBool('startTab.v15', true);
  // v1.6.0 migration: the Keys tab was inserted at index 2 - Notes
  // moved to 3 and Settings to 4. Remap the stored v1.5 values.
  if (!prefs.containsKey('startTab.v16')) {
    if (startTab == 2) startTab = 3; // was Notes
    if (startTab == 3) startTab = 4; // was Settings
    await prefs.setInt('startTab', startTab);
    await prefs.setBool('startTab.v16', true);
  }
  final clipboardClearSeconds = prefs.getInt('clipClear') ?? 30;
  final onboarded = prefs.getBool('onboarded') ?? false;

  runApp(VCTCryptApp(
    initialLang: _langFromCode(langCode),
    initialThemeIndex: themeIndex,
    initialAutoLockMinutes: autoLockMinutes,
    initialSeedColor: seedColorValue == null ? null : Color(seedColorValue),
    initialStartTab: startTab,
    initialClipboardClearSeconds: clipboardClearSeconds,
    initialOnboarded: onboarded,
  ));
}

/// v2.2.1: stored language code -> AppLanguage. Unknown / legacy codes
/// fall back to English.
AppLanguage _langFromCode(String code) {
  switch (code) {
    case 'zh':
      return AppLanguage.chinese;
    case 'fr':
      return AppLanguage.french;
    case 'de':
      return AppLanguage.german;
    case 'vi':
    case 'vi-Hani': // legacy Chữ Nôm preference -> Tiếng Việt
      return AppLanguage.vietnamese;
    default:
      return AppLanguage.english;
  }
}

class VCTCryptApp extends StatefulWidget {
  final AppLanguage initialLang;
  final int initialThemeIndex;
  final int initialAutoLockMinutes;
  final Color? initialSeedColor;
  final int initialStartTab;
  final int initialClipboardClearSeconds;
  final bool initialOnboarded;

  const VCTCryptApp({
    super.key,
    required this.initialLang,
    required this.initialThemeIndex,
    required this.initialAutoLockMinutes,
    this.initialSeedColor,
    this.initialStartTab = 0,
    this.initialClipboardClearSeconds = 30,
    this.initialOnboarded = false,
  });

  @override
  State<VCTCryptApp> createState() => _VCTCryptAppState();

  static _VCTCryptAppState of(BuildContext context) {
    return context.findAncestorStateOfType<_VCTCryptAppState>()!;
  }
}

class _VCTCryptAppState extends State<VCTCryptApp> {
  // v3.0.1: ocean blue default (was deep purple).
  static const Color _defaultSeedColor = Color(0xFF0277BD);

  late AppLanguage _lang;
  late int _themeIndex;
  late int _autoLockMinutes;
  Color? _seedColor;
  late int _startTab;
  late int _clipboardClearSeconds;
  late bool _onboarded;
  late SharedPreferences _prefs;
  Timer? _idleTimer;
  Timer? _clipboardTimer;

  /// Pulses whenever the auto-lock fires. Screens listen to this and
  /// clear any password fields they hold.
  final ValueNotifier<int> lockPulse = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _lang = widget.initialLang;
    _themeIndex = widget.initialThemeIndex;
    _autoLockMinutes = widget.initialAutoLockMinutes;
    _seedColor = widget.initialSeedColor;
    _startTab = widget.initialStartTab;
    _clipboardClearSeconds = widget.initialClipboardClearSeconds;
    _onboarded = widget.initialOnboarded;
    _loadPrefs();
    _resetIdleTimer();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _clipboardTimer?.cancel();
    lockPulse.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    _prefs = await SharedPreferences.getInstance();
  }

  AppLanguage get lang => _lang;
  int get themeIndex => _themeIndex;
  int get autoLockMinutes => _autoLockMinutes;
  Color? get seedColor => _seedColor;
  int get startTab => _startTab;
  int get clipboardClearSeconds => _clipboardClearSeconds;
  bool get onboarded => _onboarded;
  AppStrings get strings => AppStrings.of(_lang);

  Future<void> changeLanguage(AppLanguage lang) async {
    setState(() => _lang = lang);
    await _prefs.setString('lang', lang.code);
  }

  Future<void> changeTheme(int index) async {
    setState(() => _themeIndex = index);
    await _prefs.setInt('theme', index);
  }

  Future<void> setAutoLockMinutes(int minutes) async {
    setState(() => _autoLockMinutes = minutes);
    await _prefs.setInt('autolock', minutes);
    _resetIdleTimer();
  }

  /// v1.3.0: change the accent (seed) color; null resets to default.
  Future<void> setSeedColor(Color? color) async {
    setState(() => _seedColor = color);
    final prefs = await SharedPreferences.getInstance();
    if (color == null) {
      await prefs.remove('seedColor');
    } else {
      await prefs.setInt('seedColor', color.value);
    }
  }

  /// v1.3.0: which tab the app opens on (0=encrypt, 1=decrypt, 2=settings).
  Future<void> setStartTab(int index) async {
    setState(() => _startTab = index);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('startTab', index);
  }

  /// v1.3.0: clipboard auto-clear delay in seconds; -1 = off.
  Future<void> setClipboardClearSeconds(int seconds) async {
    setState(() => _clipboardClearSeconds = seconds);
    if (seconds <= 0) _clipboardTimer?.cancel();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('clipClear', seconds);
  }

  /// v1.3.0: mark the onboarding as seen (stored locally).
  Future<void> markOnboarded() async {
    if (_onboarded) return;
    _onboarded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarded', true);
  }

  /// v1.3.0: KeePass-style clipboard protection - after copying a
  /// generated password, wipe the clipboard once the delay elapses.
  void armClipboardClear() {
    _clipboardTimer?.cancel();
    if (_clipboardClearSeconds <= 0) return;
    _clipboardTimer = Timer(Duration(seconds: _clipboardClearSeconds), () {
      Clipboard.setData(const ClipboardData(text: ''));
    });
  }

  /// Call on any user activity (pointer events) to postpone auto-lock.
  void registerActivity() {
    if (_autoLockMinutes > 0) {
      _resetIdleTimer();
    }
  }

  /// v1.2.0 panic lock: immediately clear every password field in the
  /// app (same pulse the auto-lock uses, fired on demand).
  void panicLock() {
    _resetIdleTimer();
    lockPulse.value++;
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    if (_autoLockMinutes <= 0) return;
    _idleTimer = Timer(Duration(minutes: _autoLockMinutes), () {
      lockPulse.value++;
    });
  }

  ThemeMode get themeMode {
    switch (_themeIndex) {
      case 0:
        return ThemeMode.light;
      case 1:
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  @override
  Widget build(BuildContext context) {
    // M3 color scheme - user-selectable seed (v1.3.0), deep indigo default
    final seed = _seedColor ?? _defaultSeedColor;
    final lightScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );

    // v2.7.6 typography: Noto Sans SC is the base font (covers Latin for
    // English / Français / Deutsch / Tiếng Việt plus common Hanzi). The
    // bundled TH-Feon fallback was removed together with the Chữ Nôm
    // locale, which also cut ~25 MB from every build.
    final lightTheme = _buildTheme(lightScheme);
    final darkTheme = _buildTheme(darkScheme);

    return MaterialApp(
      title: strings.appName,
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      // v3.0.2: M3 Expressive-style motion theme - a slower emphasised
      // decelerate curve for theme/dialog/route transitions.
      themeAnimationDuration: expressiveMedium,
      themeAnimationCurve: expressiveDecelerate,
      // Pointer activity anywhere in the app postpones the auto-lock.
      home: Listener(
        onPointerDown: (_) => registerActivity(),
        onPointerHover: (_) => registerActivity(),
        // Not const so app-state changes (language, accent color)
        // propagate down to the screens immediately.
        child: HomeScreen(),
      ),
    );
  }

  /// v3.0.2: Material 3 Expressive-inspired theme - large 28dp shapes,
  /// pill buttons, tonal elevated surfaces, emphasised motion curves and a
  /// clearer type hierarchy (heavy display/headline, medium body).
  ThemeData _buildTheme(ColorScheme scheme) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Noto Sans SC',
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ExpressivePageTransitionsBuilder(),
          TargetPlatform.iOS: ExpressivePageTransitionsBuilder(),
          TargetPlatform.macOS: ExpressivePageTransitionsBuilder(),
          TargetPlatform.windows: ExpressivePageTransitionsBuilder(),
          TargetPlatform.linux: ExpressivePageTransitionsBuilder(),
          TargetPlatform.fuchsia: ExpressivePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 2,
        titleTextStyle: TextStyle(
          fontFamily: 'Noto Sans SC',
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.2,
          color: scheme.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // v3.0.4: a finite minimum width keeps buttons usable inside Rows
          // and Wrap (Size.fromHeight forced an infinite minimum width).
          minimumSize: const Size(64, 54),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Noto Sans SC',
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: const StadiumBorder(),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(
            fontFamily: 'Noto Sans SC',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Noto Sans SC',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withOpacity(0.45),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withOpacity(0.7),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(expressiveRadius),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.secondaryContainer,
        side: BorderSide(color: scheme.outlineVariant.withOpacity(0.6)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        minVerticalPadding: 8,
        titleTextStyle: TextStyle(
          fontFamily: 'Noto Sans SC',
          fontWeight: FontWeight.w700,
          fontSize: 16,
          color: scheme.onSurface,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: 'Noto Sans SC',
          fontWeight: FontWeight.w500,
          fontSize: 13,
          color: scheme.onSurfaceVariant,
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(expressiveRadius),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(expressiveRadius),
        ),
        iconColor: scheme.primary,
        collapsedIconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        collapsedTextColor: scheme.onSurface,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
        selectedLabelTextStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        height: 76,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Noto Sans SC',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withOpacity(0.4),
      ),
    );
    return base.copyWith(textTheme: _expressiveText(base.textTheme));
  }

  /// v3.0.2 Expressive typography; v3.0.3 uses the static Medium/Bold/Black
  /// font instances (500/700/900) so body copy stays Medium (not Thin) and
  /// headings reach Black for a clear hierarchy.
  TextTheme _expressiveText(TextTheme base) {
    TextStyle? s(
      TextStyle? style,
      FontWeight weight, {
      double? spacing,
      double? height,
    }) =>
        style?.copyWith(
          fontWeight: weight,
          letterSpacing: spacing,
          height: height,
        );

    return base.copyWith(
      displayLarge:
          s(base.displayLarge, FontWeight.w900, spacing: -0.8, height: 1.12),
      displayMedium:
          s(base.displayMedium, FontWeight.w900, spacing: -0.6, height: 1.14),
      displaySmall:
          s(base.displaySmall, FontWeight.w900, spacing: -0.4, height: 1.16),
      headlineLarge:
          s(base.headlineLarge, FontWeight.w900, spacing: -0.4, height: 1.18),
      headlineMedium:
          s(base.headlineMedium, FontWeight.w900, spacing: -0.3, height: 1.2),
      headlineSmall:
          s(base.headlineSmall, FontWeight.w900, spacing: -0.2, height: 1.22),
      titleLarge:
          s(base.titleLarge, FontWeight.w900, spacing: -0.2, height: 1.25),
      titleMedium:
          s(base.titleMedium, FontWeight.w700, spacing: -0.1, height: 1.3),
      titleSmall: s(base.titleSmall, FontWeight.w700, height: 1.3),
      bodyLarge: s(base.bodyLarge, FontWeight.w500, height: 1.45),
      bodyMedium: s(base.bodyMedium, FontWeight.w500, height: 1.45),
      bodySmall: s(base.bodySmall, FontWeight.w500, height: 1.4),
      labelLarge: s(base.labelLarge, FontWeight.w700),
      labelMedium: s(base.labelMedium, FontWeight.w700),
      labelSmall: s(base.labelSmall, FontWeight.w700),
    );
  }
}
