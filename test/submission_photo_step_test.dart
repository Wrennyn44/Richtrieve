import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/submission/data/repositories/upload_repository.dart';
import 'package:my_app/features/submission/presentation/screens/submit_screen.dart';
import 'package:my_app/features/submission/presentation/state/submission_provider.dart';

void main() {
  test('submission notifier prevents duplicate concurrent reports', () async {
    final repository = _DelayedSubmitRepository();
    final notifier = SubmissionNotifier(repository);
    addTearDown(notifier.dispose);

    Future<void> submit() => notifier.submitReport(
      title: 'Blue backpack',
      description: 'Near the library',
      category: 'Bags',
      isLost: true,
      location: 'Library',
      fullName: 'Jane Doe',
      gmailAddress: 'jane@richwell.edu.ph',
      studentIdName: 'Jane Doe',
    );

    final firstSubmission = submit();
    expect(notifier.state.isSubmitting, isTrue);
    await submit();
    expect(repository.submissionCount, 1);

    repository.completer.complete();
    await firstSubmission;

    expect(notifier.state.isSubmitting, isFalse);
    expect(notifier.state.isSuccess, isTrue);
  });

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

class _DelayedSubmitRepository extends FakeUploadRepository {
  final Completer<void> completer = Completer<void>();
  int submissionCount = 0;

  @override
  Future<void> submitItem(Map<String, dynamic> record) {
    submissionCount++;
    return completer.future;
  }
}
