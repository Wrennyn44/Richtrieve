import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_storage_api.dart';

abstract class UploadRepository {
  Future<UploadedAsset> uploadImage(
    String filePath, {
    Uint8List? bytes,
    String? fileName,
  });

  Future<UploadedAsset> uploadStudentId({
    required String filePath,
    Uint8List? bytes,
    required String fileName,
  });

  Future<void> submitItem(Map<String, dynamic> record);

  Future<void> resubmitItem(String itemId, Map<String, dynamic> record);
}

class SupabaseUploadRepository implements UploadRepository {
  SupabaseUploadRepository({
    SupabaseClient? client,
    SupabaseStorageApi? storageApi,
  }) : _client = client ?? Supabase.instance.client,
       _storageApi = storageApi ?? SupabaseStorageApi(client: client);

  final SupabaseClient _client;
  final SupabaseStorageApi _storageApi;

  Future<UploadedAsset> _uploadBytesOrPath({
    required SupabaseUploadPurpose purpose,
    required String filePath,
    required Uint8List? bytes,
    required String fileName,
  }) async {
    if (fb.FirebaseAuth.instance.currentUser == null) {
      throw StateError('Sign in before uploading report images.');
    }
    final data = bytes ?? await XFile(filePath).readAsBytes();
    return _storageApi.upload(
      bytes: data,
      fileName: fileName,
      purpose: purpose,
    );
  }

  @override
  Future<UploadedAsset> uploadImage(
    String filePath, {
    Uint8List? bytes,
    String? fileName,
  }) {
    return _uploadBytesOrPath(
      purpose: SupabaseUploadPurpose.itemImage,
      filePath: filePath,
      bytes: bytes,
      fileName: fileName ?? 'item_photo.jpg',
    );
  }

  @override
  Future<UploadedAsset> uploadStudentId({
    required String filePath,
    Uint8List? bytes,
    required String fileName,
  }) {
    return _uploadBytesOrPath(
      purpose: SupabaseUploadPurpose.studentId,
      filePath: filePath,
      bytes: bytes,
      fileName: fileName,
    );
  }

  @override
  Future<void> submitItem(Map<String, dynamic> record) async {
    if (fb.FirebaseAuth.instance.currentUser == null) {
      throw StateError('Sign in before submitting a report.');
    }
    final latitude = record['latitude'];
    final longitude = record['longitude'];
    if (latitude is! num ||
        !latitude.toDouble().isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude is! num ||
        !longitude.toDouble().isFinite ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('Choose a valid map location before submitting.');
    }

    final isLost = record['is_lost'] as bool? ?? true;
    await _client.rpc(
      'submit_item',
      params: {
        'p_item': {
          'title': record['title'] ?? 'Untitled Item',
          'description': record['description'] ?? '',
          'additional_details': record['additional_details'] ?? '',
          'category': record['category'] ?? 'Other',
          'type': isLost ? 'lost' : 'found',
          'image_url': record['image_url'],
          'image_key': record['image_key'],
          'location_name': record['location'] ?? 'Campus',
          'latitude': latitude.toDouble(),
          'longitude': longitude.toDouble(),
          if (record['date_lost'] != null) 'date_lost': record['date_lost'],
        },
        'p_identity': {
          'full_name': record['full_name'] ?? '',
          'student_id_name': record['student_id_name'] ?? '',
          'student_id_image_key': record['student_id_image_key'],
        },
      },
    );
  }

  @override
  Future<void> resubmitItem(String itemId, Map<String, dynamic> record) async {
    if (fb.FirebaseAuth.instance.currentUser == null) {
      throw StateError('Sign in before resubmitting a report.');
    }
    final latitude = record['latitude'];
    final longitude = record['longitude'];
    if (latitude is! num ||
        !latitude.toDouble().isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude is! num ||
        !longitude.toDouble().isFinite ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('Choose a valid map location before resubmitting.');
    }

    await _client.rpc(
      'resubmit_item',
      params: {
        'p_item_id': itemId,
        'p_item': {
          'title': record['title'] ?? 'Untitled Item',
          'description': record['description'] ?? '',
          'additional_details': record['additional_details'] ?? '',
          'category': record['category'] ?? 'Other',
          'image_url': record['image_url'],
          'image_key': record['image_key'],
          'location_name': record['location'] ?? 'Campus',
          'latitude': latitude.toDouble(),
          'longitude': longitude.toDouble(),
          if (record['date_lost'] != null) 'date_lost': record['date_lost'],
        },
      },
    );
  }
}
