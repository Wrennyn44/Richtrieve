import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/app.dart';

void main() {
  testWidgets('App smoke test — onboarding loads', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: LostAndFoundApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Privacy First'), findsOneWidget);
    expect(find.text('Safe & Private'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });
}
