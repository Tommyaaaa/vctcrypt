import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vctcrypt/widgets/expressive.dart';

void main() {
  testWidgets('floating nav bar, select field and button group render (v3.0.3)',
      (tester) async {
    var navIndex = 0;
    var selected = 1;
    String? chosen;

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ExpressiveButtonGroup<int>(
                options: const [
                  ExpressiveGroupOption(value: 0, label: 'Light'),
                  ExpressiveGroupOption(value: 1, label: 'Dark'),
                  ExpressiveGroupOption(value: 2, label: 'System'),
                ],
                selected: selected,
                onSelected: (v) => setState(() => selected = v),
              ),
              const SizedBox(height: 16),
              ExpressiveSelectField<String>(
                sheetTitle: 'Language',
                leadingIcon: Icons.translate_rounded,
                value: chosen ?? 'en',
                options: const [
                  ExpressiveGroupOption(
                      value: 'en', label: 'English', badge: 'EN'),
                  ExpressiveGroupOption(
                      value: 'zh', label: '简体中文', badge: 'ZH'),
                ],
                onChanged: (v) => setState(() => chosen = v),
              ),
            ],
          ),
        ),
        bottomNavigationBar: ExpressiveFloatingNavBar(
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

    // Button group selection updates.
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(selected, 0);

    // Select field opens the bottom sheet and chooses an option.
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('简体中文'), findsOneWidget);
    await tester.tap(find.text('简体中文'));
    await tester.pumpAndSettle();
    expect(chosen, 'zh');
    expect(find.text('简体中文'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
