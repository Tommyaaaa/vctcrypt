import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vctcrypt/i18n/strings.dart';
import 'package:vctcrypt/main.dart';
import 'package:vctcrypt/screens/notes_screen.dart';
import 'package:vctcrypt/screens/settings_screen.dart';
import 'package:vctcrypt/widgets/expressive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('v3.0.4 UI regressions: nav bar, selectors and duress row',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'onboarded': true, 'whatsNew': 'v3.0.4'});
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const VCTCryptApp(
      initialLang: AppLanguage.english,
      initialThemeIndex: 1,
      initialAutoLockMinutes: 5,
      initialOnboarded: true,
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'startup');

    // Real M3 Expressive flexible navigation bar: no nested outer pill.
    expect(find.byType(ExpressiveNavBar), findsOneWidget);

    // Expand advanced options on Encrypt and make sure the decoy file picker
    // row is laid out finitely (the infinite minimum width bug removed).
    final advanced = find.byIcon(Icons.enhanced_encryption);
    await tester.ensureVisible(advanced);
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'encrypt expanded');
    final attach = find.byIcon(Icons.attach_file);
    expect(attach, findsOneWidget);
    final attachSize = tester.getSize(attach);
    expect(attachSize.width.isFinite, isTrue);
    // The tappable button around the paperclip has a bounded width.
    final outlined = find.ancestor(
      of: attach,
      matching: find.byWidgetPredicate((w) => w is OutlinedButton),
    );
    expect(outlined, findsOneWidget);
    final btnSize = tester.getSize(outlined);
    expect(btnSize.width.isFinite, isTrue);
    expect(btnSize.width, lessThan(390));

    // Notes screen top selector uses the M3 Expressive horizontal button group.
    await tester.tap(find.byIcon(Icons.sticky_note_2_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'notes');
    expect(find.byType(NotesScreen), findsOneWidget);
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    expect(
      find.descendant(
        of: find.byType(NotesScreen),
        matching: find.byType(ExpressiveButtonGroup<bool>),
      ),
      findsOneWidget,
    );

    // Settings: language is a vertical group, theme a horizontal group.
    // Widen to a medium window (also exercises the horizontal nav bar).
    tester.view.physicalSize = const Size(700, 932);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'settings');
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(ExpressiveVerticalButtonGroup<AppLanguage>),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(ExpressiveButtonGroup<int>),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
