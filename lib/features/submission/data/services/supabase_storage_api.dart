import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UploadedAsset {
  const UploadedAsset({required this.key, this.publicUrl});

  final String key;
  final String? publicUrl;
}

enum SupabaseUploadPurpose { itemImage, studentId }

class SupabaseStorageApi {
  SupabaseStorageApi({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<String> _requireUserId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Sign in before uploading or viewing private images.');
    }
    return userId;
  }

  Future<UploadedAsset> upload({
    required Uint8List bytes,
    required String fileName,
    required SupabaseUploadPurpose purpose,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError.value(
        bytes.length,
        'bytes',
        'Image cannot be empty.',
      );
    }
    final userId = await _requireUserId();
    final extension = _extension(fileName);
    final contentType = _contentType(extension);
    final token = _randomToken();
    final isPrivate = purpose == SupabaseUploadPurpose.studentId;
    final bucket = isPrivate ? 'student-id-images' : 'report-images';
    final key = isPrivate
        ? 'student-ids/$userId/$token.$extension'
        : 'items/$userId/$token.$extension';

    await _client.storage
        .from(bucket)
        .uploadBinary(
          key,
          bytes,
          fileOptions: FileOptions(contentType: contentType),
        );

    return UploadedAsset(
      key: key,
      publicUrl: isPrivate
          ? null
          : _client.storage.from(bucket).getPublicUrl(key),
    );
  }

  Future<String> privateImageUrl(String key) async {
    await _requireUserId();
    if (!key.startsWith('student-ids/')) {
      throw ArgumentError.value(key, 'key', 'Invalid private image key.');
    }
    final signedUrl = await _client.storage
        .from('student-id-images')
        .createSignedUrl(key, 300);
    return signedUrl;
  }

  String _extension(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      throw ArgumentError.value(
        fileName,
        'fileName',
        'Choose a JPEG, PNG, or WebP image.',
      );
    }
    return extension == 'jpeg' ? 'jpg' : extension;
  }

  String _contentType(String extension) => switch (extension) {
    'jpg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => throw StateError('Unsupported image extension.'),
  };

  String _randomToken() {
    final random = Random.secure();
    return List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}

final supabaseStorageApiProvider = Provider<SupabaseStorageApi>((ref) {
  return SupabaseStorageApi();
});

final privateImageUrlProvider = FutureProvider.family<String, String>((
  ref,
  key,
) {
  return ref.watch(supabaseStorageApiProvider).privateImageUrl(key);
});
