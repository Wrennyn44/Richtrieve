import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/app.dart';
import 'package:my_app/core/routing/app_router.dart';
import 'package:my_app/features/home/presentation/screens/home_screen.dart';
import 'package:my_app/features/profile/presentation/screens/profile_screen.dart';

void main() {
  testWidgets('app loads onboarding screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LostAndFoundApp()));

    await tester.pumpAndSettle();

    expect(find.text('Privacy First'), findsOneWidget);
    expect(find.text('Safe & Private'), findsOneWidget);
  });

  testWidgets('feed is empty when there are no reports', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: HomeScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('No items found'), findsOneWidget);
    expect(find.textContaining('Casio'), findsNothing);
  });

  testWidgets('profile contains no demo details or posts', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));

    expect(find.text('Your profile is empty'), findsOneWidget);
    expect(find.text('Alex M.'), findsNothing);
    expect(find.text('Active Posts'), findsNothing);
    expect(find.text('History'), findsNothing);
  });

  testWidgets('settings replaces inbox in the bottom navigation', (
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
    await tester.pumpAndSettle();

    final destinations = tester
        .widget<NavigationBar>(find.byType(NavigationBar))
        .destinations
        .whereType<NavigationDestination>()
        .map((destination) => destination.label);
    expect(destinations, contains('Settings'));
    expect(destinations, isNot(contains('Inbox')));
    expect(find.text('Settings'), findsWidgets);
  });
}
