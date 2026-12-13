import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

class UploadedAsset {
  const UploadedAsset({required this.key, this.publicUrl});

  final String key;
  final String? publicUrl;
}

enum R2UploadPurpose { itemImage, studentId }

class R2StorageApi {
  R2StorageApi({http.Client? client}) : _client = client ?? http.Client();

  static const _baseUrl = String.fromEnvironment('UPLOAD_API_BASE_URL');

  final http.Client _client;

  Uri _endpoint(String path) {
    final baseUrl = _baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (baseUrl.isEmpty) {
      throw StateError(
        'UPLOAD_API_BASE_URL is not configured for this Flutter build.',
      );
    }
    return Uri.parse('$baseUrl/$path');
  }

  Future<String> _requireIdToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in before uploading or viewing private images.');
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('Could not obtain an authentication token.');
    }
    return token;
  }

  Future<UploadedAsset> upload({
    required Uint8List bytes,
    required String fileName,
    required R2UploadPurpose purpose,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError.value(
        bytes.length,
        'bytes',
        'Image cannot be empty.',
      );
    }
    final contentType = _contentType(fileName);
    final token = await _requireIdToken();
    final presignResponse = await _client.post(
      _endpoint('v1/uploads/presign'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'purpose': switch (purpose) {
          R2UploadPurpose.itemImage => 'item_image',
          R2UploadPurpose.studentId => 'student_id',
        },
        'contentType': contentType,
        'sizeBytes': bytes.length,
      }),
    );
    final presign = _decodeResponse(presignResponse);
    final uploadUrl = presign['uploadUrl'];
    final uploadId = presign['uploadId'];
    final key = presign['key'];
    if (uploadUrl is! String ||
        uploadId is! String ||
        key is! String ||
        uploadUrl.isEmpty ||
        uploadId.isEmpty ||
        key.isEmpty) {
      throw StateError(
        'Upload service returned an invalid upload instruction.',
      );
    }

    final putResponse = await _client.put(
      Uri.parse(uploadUrl),
      headers: {'Content-Type': contentType},
      body: bytes,
    );
    if (putResponse.statusCode < 200 || putResponse.statusCode >= 300) {
      throw StateError(
        'Image upload to Cloudflare R2 failed '
        '(${putResponse.statusCode}).',
      );
    }

    final completionResponse = await _client.post(
      _endpoint('v1/uploads/$uploadId/complete'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    final completed = _decodeResponse(completionResponse);
    final completedKey = completed['key'];
    if (completedKey is! String || completedKey != key) {
      throw StateError('Upload service could not verify the uploaded image.');
    }

    final publicUrl = completed['imageUrl'];
    if (purpose == R2UploadPurpose.itemImage &&
        (publicUrl is! String || publicUrl.isEmpty)) {
      throw StateError('Upload service did not return a public image URL.');
    }
    if (purpose == R2UploadPurpose.studentId && publicUrl != null) {
      throw StateError(
        'Private verification images must not have a public URL.',
      );
    }
    return UploadedAsset(
      key: key,
      publicUrl: publicUrl is String ? publicUrl : null,
    );
  }

  Future<String> privateImageUrl(String key) async {
    final token = await _requireIdToken();
    final response = await _client.post(
      _endpoint('v1/images/private-download'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'key': key}),
    );
    final result = _decodeResponse(response);
    final url = result['downloadUrl'];
    if (url is! String || url.isEmpty) {
      throw StateError('Upload service returned an invalid private image URL.');
    }
    return url;
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Object? payload;
    try {
      payload = jsonDecode(response.body);
    } on FormatException {
      throw StateError(
        'Upload service returned an invalid response '
        '(${response.statusCode}).',
      );
    }
    if (payload is! Map<String, dynamic>) {
      throw StateError(
        'Upload service returned an invalid response (${response.statusCode}).',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = payload['error'];
      throw StateError(
        message is String && message.isNotEmpty
            ? message
            : 'Upload service request failed (${response.statusCode}).',
      );
    }
    return payload;
  }

  String _contentType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => throw ArgumentError.value(
        fileName,
        'fileName',
        'Choose a JPEG, PNG, or WebP image.',
      ),
    };
  }

  void close() => _client.close();
}

final r2StorageApiProvider = Provider<R2StorageApi>((ref) {
  final api = R2StorageApi();
  ref.onDispose(api.close);
  return api;
});

final privateImageUrlProvider = FutureProvider.family<String, String>((
  ref,
  key,
) {
  return ref.watch(r2StorageApiProvider).privateImageUrl(key);
});
