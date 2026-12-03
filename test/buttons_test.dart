import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/shared/widgets/buttons/press_scale.dart';
import 'package:my_app/shared/widgets/primary_button.dart';

void main() {
  testWidgets('press scale animates down and returns after release', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: PressScale(
              child: ColoredBox(
                key: Key('press-target'),
                color: Colors.blue,
                child: SizedBox(width: 100, height: 48),
              ),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('press-target'))),
    );
    await tester.pump(const Duration(milliseconds: 70));
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.975,
    );

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 140));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });

  testWidgets('loading primary button is disabled and preserves its height', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PrimaryButton(
              text: 'Submit',
              isLoading: true,
              onPressed: () => presses++,
            ),
          ),
        ),
      ),
    );

    final button = find.byType(ElevatedButton);
    expect(tester.getSize(button).height, 52);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(button);
    expect(presses, 0);
  });
}
