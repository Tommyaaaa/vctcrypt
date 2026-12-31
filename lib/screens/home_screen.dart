/// VCTCrypt - Home Screen with Adaptive Layout
/// Mobile: BottomNavigationBar | Desktop: NavigationRail
///
/// v1.5.0: fourth tab (Secure Notes) inserted at index 2; desktop
/// keyboard shortcuts Ctrl+1..4 (switch tab) and Ctrl+L (panic lock).
/// v1.6.0: fifth tab (Keys) inserted at index 2; shortcuts Ctrl+1..5.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../platform/vfs.dart';
import '../utils/launch_intent.dart';
import '../widgets/expressive.dart';
import '../widgets/hero_header.dart';
import '../widgets/onboarding.dart';
import 'encrypt_screen.dart';
import 'decrypt_screen.dart';
import 'keys_screen.dart';
import 'notes_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    final app = VCTCryptApp.of(context);
    // v1.3.0: user-selected start page. v1.6.0: 0..4 (Keys added).
    _currentIndex = app.startTab.clamp(0, 4);
    // v3.0.0: a file handed to the app switches to the matching tab.
    launchIntent.addListener(_onLaunchIntent);
    final initial = launchIntent.value;
    if (initial != null) {
      _currentIndex = initial.decrypt ? 1 : 0;
    }
    // v1.3.0: show the onboarding guide once, on first launch.
    if (!app.onboarded) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await showOnboarding(context, firstLaunch: true);
        await VCTCryptApp.of(context).markOnboarded();
      });
    } else {
      // v3.0.1: one-shot "what's new" sheet after an upgrade.
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowWhatsNew());
    }
  }

  Future<void> _maybeShowWhatsNew() async {
    if (!mounted) return;
    final strings = VCTCryptApp.of(context).strings;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('whatsNew') == strings.appVersion) return;
    await prefs.setString('whatsNew', strings.appVersion);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.auto_awesome,
            color: Theme.of(ctx).colorScheme.primary, size: 28),
        title: Text(strings.whatsNewTitle),
        content: SingleChildScrollView(
          child: Text(
            strings.whatsNewBody,
            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(height: 1.6),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(strings.dialogOk),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    launchIntent.removeListener(_onLaunchIntent);
    super.dispose();
  }

  void _onLaunchIntent() {
    final i = launchIntent.value;
    if (i == null || !mounted) return;
    setState(() => _currentIndex = i.decrypt ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) {
    final appState = VCTCryptApp.of(context);
    final strings = appState.strings;
    final theme = Theme.of(context);

    // Not const: rebuilds when the app state (language, accent color)
    // changes so the screens pick up fresh strings.
    final screens = <Widget>[
      EncryptScreen(),
      DecryptScreen(),
      const KeysScreen(),
      const NotesScreen(),
      SettingsScreen(strings: strings),
    ];

    // v1.5.0: desktop keyboard shortcuts. CallbackShortcuts takes
    // plain void callbacks (not Intents). `control` maps to Cmd on
    // macOS automatically. Bare digits are NOT bound so typing in
    // password fields can never switch tabs.
    Widget withShortcuts(Widget child) {
      if (isMobileApp) return child;
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.digit1, control: true): () =>
              _switchTab(0),
          const SingleActivator(LogicalKeyboardKey.digit2, control: true): () =>
              _switchTab(1),
          const SingleActivator(LogicalKeyboardKey.digit3, control: true): () =>
              _switchTab(2),
          const SingleActivator(LogicalKeyboardKey.digit4, control: true): () =>
              _switchTab(3),
          const SingleActivator(LogicalKeyboardKey.digit5, control: true): () =>
              _switchTab(4),
          const SingleActivator(LogicalKeyboardKey.keyL, control: true): () {
            VCTCryptApp.of(context).panicLock();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(strings.panicLocked)),
            );
          },
        },
        child: Focus(autofocus: true, child: child),
      );
    }

    final navDestinations = [
      ExpressiveNavDestination(
        icon: Icons.lock_outline,
        selectedIcon: Icons.lock,
        label: strings.navEncrypt,
      ),
      ExpressiveNavDestination(
        icon: Icons.lock_open_outlined,
        selectedIcon: Icons.lock_open,
        label: strings.navDecrypt,
      ),
      ExpressiveNavDestination(
        icon: Icons.vpn_key_outlined,
        selectedIcon: Icons.key,
        label: strings.navKeys,
      ),
      ExpressiveNavDestination(
        icon: Icons.sticky_note_2_outlined,
        selectedIcon: Icons.sticky_note_2,
        label: strings.navNotes,
      ),
      ExpressiveNavDestination(
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings,
        label: strings.navSettings,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // v3.0.3: the M3E floating pill bottom bar is the primary navigation
        // on phones, tablets and typical desktop/web windows. Only very wide
        // windows (>= 1600 px) switch to the adaptive floating rail.
        final isWide = constraints.maxWidth >= 1600;
        final scheme = theme.colorScheme;

        if (isWide) {
          return withShortcuts(Scaffold(
            body: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(expressiveRadius),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                              theme.brightness == Brightness.dark
                                  ? 0.35
                                  : 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(expressiveRadius),
                      child: NavigationRail(
                        backgroundColor: scheme.surfaceContainerLow,
                        selectedIndex: _currentIndex,
                        onDestinationSelected: (i) =>
                            setState(() => _currentIndex = i),
                        extended: constraints.maxWidth >= 1800,
                        minExtendedWidth: 220,
                        leading: Padding(
                          padding: const EdgeInsets.only(top: 20, bottom: 14),
                          child: Column(
                            children: [
                              // v3.0.2: gradient app mark (the large hero card was
                              // removed from the Encrypt screen).
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: heroGradient(theme),
                                ),
                                child: const Icon(Icons.shield_rounded,
                                    color: Colors.white, size: 26),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                strings.appName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        destinations: [
                          for (final d in navDestinations)
                            NavigationRailDestination(
                              icon: Icon(d.icon),
                              selectedIcon: Icon(d.selectedIcon),
                              label: Text(d.label),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: _animatedScreen(screens)),
              ],
            ),
          ));
        }

        // Phone / tablet / typical web window: M3E floating bottom bar.
        return withShortcuts(Scaffold(
          backgroundColor: scheme.surface,
          body: _animatedScreen(screens),
          bottomNavigationBar: ExpressiveFloatingNavBar(
            destinations: navDestinations,
            selectedIndex: _currentIndex,
            onSelected: (i) => setState(() => _currentIndex = i),
          ),
        ));
      },
    );
  }

  /// v3.0.1: soft fade/slide between tabs (keeps the single-screen lifecycle
  /// so a screen still disposes its temporary files when you leave it).
  /// v3.0.2: M3 Expressive fade-through: emphasised decelerate curve with a
  /// gentle shared-axis slide + scale morph.
  Widget _animatedScreen(List<Widget> screens) {
    return AnimatedSwitcher(
      duration: expressiveMedium,
      switchInCurve: expressiveDecelerate,
      switchOutCurve: expressiveAccelerate,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.035, 0),
            end: Offset.zero,
          ).animate(animation),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(animation),
            child: child,
          ),
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey<int>(_currentIndex),
        child: screens[_currentIndex],
      ),
    );
  }

  void _switchTab(int index) {
    setState(() => _currentIndex = index.clamp(0, 4));
  }
}
