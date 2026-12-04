import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/app.dart';
import 'package:my_app/core/routing/app_router.dart';
import 'package:my_app/features/home/presentation/screens/home_screen.dart';
import 'package:my_app/features/profile/presentation/screens/settings_screen.dart';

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

  testWidgets('settings renders combined profile hero, appearance, and logout', (
    tester,
  ) async {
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
