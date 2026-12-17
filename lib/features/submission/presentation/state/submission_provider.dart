import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/upload_repository.dart';

final uploadRepositoryProvider = Provider<UploadRepository>((ref) {
  return SupabaseUploadRepository();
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
    Uint8List? itemImageBytes,
    String? itemImageFileName,
    required String fullName,
    required String gmailAddress,
    required String studentIdName,
    String? studentIdPath,
    Uint8List? studentIdBytes,
    String? studentIdFileName,
    double? latitude,
    double? longitude,
    DateTime? dateLost,
    String additionalDetails = '',
    String? existingItemId,
  }) async {
    if (state.isSubmitting) return;
    state = const SubmissionState(isSubmitting: true);
    try {
      String? itemImageUrl;
      String? itemImageKey;
      if (imagePath != null || itemImageBytes != null) {
        final uploaded = await _uploadRepository.uploadImage(
          imagePath ?? 'item_photo.jpg',
          bytes: itemImageBytes,
          fileName: itemImageFileName,
        );
        itemImageUrl = uploaded.publicUrl;
        itemImageKey = uploaded.key;
      }

      String? studentIdUrl;
      String? studentIdKey;
      if (studentIdPath != null || studentIdBytes != null) {
        final uploaded = await _uploadRepository.uploadStudentId(
          filePath: studentIdPath ?? 'student-id.jpg',
          bytes: studentIdBytes,
          fileName: studentIdFileName ?? 'student-id.jpg',
        );
        studentIdUrl = uploaded.publicUrl;
        studentIdKey = uploaded.key;
      }

      final payload = <String, dynamic>{
        'title': title,
        'description': description,
        'additional_details': additionalDetails,
        'category': category,
        'is_lost': isLost,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        if (dateLost != null) 'date_lost': dateLost.toUtc().toIso8601String(),
        'status': 'pending',
        'full_name': fullName,
        'gmail_address': gmailAddress,
        'student_id_name': studentIdName,
        'identity_status': 'pending',
        'student_id_image_url': ?studentIdUrl,
        'student_id_image_key': ?studentIdKey,
        'image_url': ?itemImageUrl,
        'image_key': ?itemImageKey,
      };

      if (existingItemId != null) {
        await _uploadRepository.resubmitItem(existingItemId, payload);
      } else {
        await _uploadRepository.submitItem(payload);
      }
      state = state.copyWith(isSubmitting: false, isSuccess: true);
    } catch (e) {
      state = state.copyWith(isSubmitting: false, error: e.toString());
    } finally {
      if (state.isSubmitting) {
        state = state.copyWith(isSubmitting: false, error: state.error);
      }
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
