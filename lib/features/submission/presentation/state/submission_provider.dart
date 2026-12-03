import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/upload_repository.dart';

final uploadRepositoryProvider = Provider<UploadRepository>((ref) {
  return FakeUploadRepository();
});

class SubmissionState {
  final bool isSubmitting;
  final bool isSuccess;
  final String? error;

  const SubmissionState({
    this.isSubmitting = false,
    this.isSuccess = false,
    this.error,
  });

  SubmissionState copyWith({
    bool? isSubmitting,
    bool? isSuccess,
    String? error,
  }) {
    return SubmissionState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      error: error,
    );
  }
}

class SubmissionNotifier extends StateNotifier<SubmissionState> {
  final UploadRepository _uploadRepository;

  SubmissionNotifier(this._uploadRepository) : super(const SubmissionState());

  Future<void> submitReport({
    required String title,
    required String description,
    required String category,
    required bool isLost,
    required String location,
    String? imagePath,
  }) async {
    state = const SubmissionState(isSubmitting: true);
    try {
      if (imagePath != null) {
        await _uploadRepository.uploadImage(imagePath);
      }
      await Future<void>.delayed(const Duration(milliseconds: 800));
      state = state.copyWith(isSubmitting: false, isSuccess: true);
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
    }
  }

  void reset() {
    state = const SubmissionState();
  }
}

final submissionProvider =
    StateNotifierProvider<SubmissionNotifier, SubmissionState>((ref) {
      return SubmissionNotifier(ref.watch(uploadRepositoryProvider));
    });
