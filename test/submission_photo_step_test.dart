import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/auth/data/repositories/auth_repository.dart';
import 'package:my_app/features/auth/presentation/state/auth_provider.dart';
import 'package:my_app/features/submission/data/repositories/upload_repository.dart';
import 'package:my_app/features/submission/data/services/supabase_storage_api.dart';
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
        ProviderScope(
          overrides: [
            uploadRepositoryProvider.overrideWithValue(_TestUploadRepository()),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          ],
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
}

class _TestUploadRepository implements UploadRepository {
  @override
  Future<UploadedAsset> uploadImage(
    String filePath, {
    Uint8List? bytes,
    String? fileName,
  }) => throw UnimplementedError();

  @override
  Future<UploadedAsset> uploadStudentId({
    required String filePath,
    Uint8List? bytes,
    required String fileName,
  }) => throw UnimplementedError();

  @override
  Future<void> submitItem(Map<String, dynamic> record) async {}

  @override
  Future<void> resubmitItem(String itemId, Map<String, dynamic> record) async {}
}

class _DelayedSubmitRepository implements UploadRepository {
  final Completer<void> completer = Completer<void>();
  int submissionCount = 0;

  @override
  Future<UploadedAsset> uploadImage(
    String filePath, {
    Uint8List? bytes,
    String? fileName,
  }) => throw UnimplementedError();

  @override
  Future<UploadedAsset> uploadStudentId({
    required String filePath,
    Uint8List? bytes,
    required String fileName,
  }) => throw UnimplementedError();

  @override
  Future<void> submitItem(Map<String, dynamic> record) {
    submissionCount++;
    return completer.future;
  }

  @override
  Future<void> resubmitItem(String itemId, Map<String, dynamic> record) async {}
}
