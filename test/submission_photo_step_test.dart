import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/submission/presentation/screens/submit_screen.dart';

void main() {
  for (final viewport in [const Size(320, 640), const Size(390, 844)]) {
    testWidgets('photo step fits ${viewport.width}x${viewport.height}', (
      tester,
    ) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: SubmissionWizardScreen(isLostItem: true)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add a Photo'), findsOneWidget);
      expect(
        find.text('Supported formats: JPG, PNG  •  Max size: 10 MB'),
        findsOneWidget,
      );
      expect(find.widgetWithText(ElevatedButton, 'Camera'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Gallery'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('report location map shows the tapped coordinates', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SubmissionWizardScreen(isLostItem: true)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Next'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Tap the campus image to place a pin. Coordinates are approximate.',
      ),
      findsOneWidget,
    );
    await tester.tapAt(tester.getCenter(find.byType(AspectRatio)));
    await tester.pump();

    expect(find.text('14.906020° N, 120.895480° E'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) {
        if (widget is! Image) return false;
        final image = widget.image;
        return image is AssetImage &&
            image.assetName == 'assets/images/campus-map.jpg';
      }),
      findsOneWidget,
    );
  });
}
