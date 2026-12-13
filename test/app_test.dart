import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/app.dart';
import 'package:my_app/core/routing/app_router.dart';
import 'package:my_app/features/home/presentation/screens/home_screen.dart';
import 'package:my_app/features/profile/presentation/screens/settings_screen.dart';
import 'package:my_app/shared/widgets/info_card.dart';

void main() {
  testWidgets('app loads onboarding screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LostAndFoundApp()));

    await tester.pumpAndSettle();

    expect(find.text('Safe & Private'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('feed is empty when there are no reports', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: HomeScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('No reports yet'), findsOneWidget);
    expect(find.textContaining('Casio'), findsNothing);
  });

  testWidgets(
    'settings renders combined profile hero, appearance, and logout',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: SettingsScreen())),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.text('PROFILE & SETTINGS'), findsOneWidget);
      expect(find.text('Reported'), findsOneWidget);
      expect(find.text('Resolved'), findsOneWidget);
      expect(find.text('MY INFORMATION'), findsOneWidget);
      expect(find.text('ACTIVITY'), findsOneWidget);
      expect(find.text('My reports'), findsOneWidget);
      expect(find.text('Resolved items'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    },
  );

  testWidgets('profile information values align in a shared column', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: InfoCard(
              rows: const [
                InfoRowData(label: 'First name', value: 'Ada'),
                InfoRowData(label: 'Last name', value: 'Lovelace'),
                InfoRowData(label: 'Username', value: 'ada'),
                InfoRowData(label: 'Email', value: 'ada@example.edu'),
                InfoRowData(label: 'Student ID', value: '240240'),
              ],
            ),
          ),
        ),
      ),
    );

    final valueLeft = tester.getTopLeft(find.text('Ada')).dx;
    for (final value in ['Lovelace', 'ada', 'ada@example.edu', '240240']) {
      expect(tester.getTopLeft(find.text(value)).dx, closeTo(valueLeft, 0.1));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom navigation has 4 tabs: Feed, Map, Pending, Settings', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    router.go('/settings');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.text('Feed'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
