import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vctcrypt/widgets/expressive.dart';

void main() {
  testWidgets(
      'M3E nav bar, horizontal/vertical button groups and choice group render '
      '(v3.0.4)', (tester) async {
    var navIndex = 0;
    var selected = 1;
    var language = 'zh';
    var autoLock = 5;

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ExpressiveButtonGroup<int>(
                options: const [
                  ExpressiveGroupOption(
                      value: 0, label: 'Light', icon: Icons.light_mode),
                  ExpressiveGroupOption(
                      value: 1, label: 'Dark', icon: Icons.dark_mode),
                  ExpressiveGroupOption(
                      value: 2, label: 'System', icon: Icons.auto_mode),
                ],
                selected: selected,
                onSelected: (v) => setState(() => selected = v),
              ),
              const SizedBox(height: 16),
              ExpressiveVerticalButtonGroup<String>(
                options: const [
                  ExpressiveGroupOption(
                      value: 'en', label: 'English', badge: 'EN'),
                  ExpressiveGroupOption(
                      value: 'zh', label: '简体中文', badge: 'ZH'),
                ],
                selected: language,
                onSelected: (v) => setState(() => language = v),
              ),
              const SizedBox(height: 16),
              ExpressiveChoiceGroup<int>(
                options: const [
                  ExpressiveGroupOption(value: -1, label: 'Off'),
                  ExpressiveGroupOption(value: 5, label: '5 min'),
                ],
                selected: autoLock,
                onSelected: (v) => setState(() => autoLock = v),
              ),
            ],
          ),
        ),
        bottomNavigationBar: ExpressiveNavBar(
          destinations: const [
            ExpressiveNavDestination(
                icon: Icons.lock_outline,
                selectedIcon: Icons.lock,
                label: 'Encrypt'),
            ExpressiveNavDestination(
                icon: Icons.lock_open_outlined,
                selectedIcon: Icons.lock_open,
                label: 'Decrypt'),
          ],
          selectedIndex: navIndex,
          onSelected: (i) => navIndex = i,
        ),
      ),
    ));
    expect(find.text('Encrypt'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);

    // Horizontal standard button group: separate pill buttons, no outer
    // container wrapping them.
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(selected, 0);

    // Vertical language selector selects in place (no modal bottom sheet).
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(language, 'en');
    expect(find.text('简体中文'), findsOneWidget);

    // Choice group still selects.
    await tester.tap(find.text('Off'));
    await tester.pumpAndSettle();
    expect(autoLock, -1);

    // Nav bar tap updates selection.
    await tester.tap(find.text('Decrypt'));
    await tester.pumpAndSettle();
    expect(navIndex, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('M3E nav bar uses horizontal items on medium widths',
      (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        bottomNavigationBar: ExpressiveNavBar(
          destinations: const [
            ExpressiveNavDestination(
                icon: Icons.lock_outline,
                selectedIcon: Icons.lock,
                label: 'Encrypt'),
            ExpressiveNavDestination(
                icon: Icons.lock_open_outlined,
                selectedIcon: Icons.lock_open,
                label: 'Decrypt'),
            ExpressiveNavDestination(
                icon: Icons.vpn_key_outlined,
                selectedIcon: Icons.key,
                label: 'Keys'),
          ],
          selectedIndex: 1,
          onSelected: (_) {},
        ),
      ),
    ));
    expect(find.text('Encrypt'), findsOneWidget);
    expect(find.text('Keys'), findsOneWidget);
    // Bar is the M3 Expressive 64dp flexible bar.
    expect(tester.getSize(find.byType(ExpressiveNavBar)).height, 64);
    expect(tester.takeException(), isNull);
  });
}
