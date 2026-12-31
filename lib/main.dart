/// VCTCrypt - Flutter GUI Version
/// Author: Tommy
/// Material Design 3 + Adaptive Layout (mobile & desktop)

import 'dart:async';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, MethodChannel;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n/strings.dart';
import 'platform/vfs.dart' as vfs;
import 'screens/home_screen.dart';
import 'utils/launch_intent.dart';
import 'utils/usage_stats.dart';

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
  String? launchPath;
  var launchDecrypt = false;
  for (final a in args) {
    if (a == '--decrypt' || a == '-d') {
      launchDecrypt = true;
    } else if (!a.startsWith('-') && launchPath == null) {
      launchPath = a;
    }
  }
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

  /// v3.0.1: refreshed Material 3 theme - rounder cards/inputs, tonal
  /// surfaces, pill indicators and floating snackbars.
  ThemeData _buildTheme(ColorScheme scheme) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Noto Sans SC',
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 2,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        filled: true,
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: scheme.outlineVariant.withOpacity(0.45),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: scheme.outlineVariant.withOpacity(0.6)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
        selectedLabelTextStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        height: 68,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogTheme(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withOpacity(0.4),
      ),
    );
    return base.copyWith(textTheme: _bolderText(base.textTheme));
  }

  /// v2.2.1 typography: bump every Material text role two weight steps
  /// (400→600, 500→700, capped at 700) so Chinese reads visibly bolder
  /// than the old thin look, while the M3 hierarchy (headline vs body
  /// vs label) stays intact. Already-bold styles (700+) are left alone.
  TextTheme _bolderText(TextTheme base) {
    TextStyle? bump(TextStyle? style) {
      if (style == null) return null;
      const maxIndex = 6; // FontWeight.w700
      final current = style.fontWeight?.index ?? FontWeight.w400.index;
      final next = current >= maxIndex - 1 ? maxIndex : current + 2;
      return style.copyWith(fontWeight: FontWeight.values[next]);
    }

    return base.copyWith(
      displayLarge: bump(base.displayLarge),
      displayMedium: bump(base.displayMedium),
      displaySmall: bump(base.displaySmall),
      headlineLarge: bump(base.headlineLarge),
      headlineMedium: bump(base.headlineMedium),
      headlineSmall: bump(base.headlineSmall),
      titleLarge: bump(base.titleLarge),
      titleMedium: bump(base.titleMedium),
      titleSmall: bump(base.titleSmall),
      bodyLarge: bump(base.bodyLarge),
      bodyMedium: bump(base.bodyMedium),
      bodySmall: bump(base.bodySmall),
      labelLarge: bump(base.labelLarge),
      labelMedium: bump(base.labelMedium),
      labelSmall: bump(base.labelSmall),
    );
  }
}
