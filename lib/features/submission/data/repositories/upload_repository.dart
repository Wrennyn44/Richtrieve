import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../services/r2_storage_api.dart';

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
}

class CloudflareUploadRepository implements UploadRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final R2StorageApi _storageApi;

  CloudflareUploadRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    R2StorageApi? storageApi,
  }) : _storageApi = storageApi ?? R2StorageApi(),
       _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  Future<UploadedAsset> _uploadBytesOrPath({
    required R2UploadPurpose purpose,
    required String filePath,
    required Uint8List? bytes,
    required String fileName,
  }) async {
    if (_auth.currentUser == null) {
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
      purpose: R2UploadPurpose.itemImage,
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
      purpose: R2UploadPurpose.studentId,
      filePath: filePath,
      bytes: bytes,
      fileName: fileName,
    );
  }

  @override
  Future<void> submitItem(Map<String, dynamic> record) async {
    final user = _auth.currentUser;
    if (user == null) {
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
    final docRef = _firestore.collection('items').doc();
    final batch = _firestore.batch();
    final isLost = record['is_lost'] as bool? ?? true;
    final fullName = (record['full_name'] as String?)?.trim() ?? '';
    final userName = fullName.isNotEmpty
        ? fullName
        : (user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : 'Community Member');

    batch.set(docRef, {
      'id': docRef.id,
      'title': record['title'] ?? 'Untitled Item',
      'description': record['description'] ?? '',
      'category': record['category'] ?? 'Other',
      'type': isLost ? 'lost' : 'found',
      'is_lost': isLost,
      'imageUrl': record['image_url'],
      'imageKey': record['image_key'],
      'locationName': record['location'] ?? 'Campus',
      'latitude': (record['latitude'] as num?)?.toDouble() ?? 0.0,
      'longitude': (record['longitude'] as num?)?.toDouble() ?? 0.0,
      'distanceMiles': 0.2,
      'reportedAt': FieldValue.serverTimestamp(),
      'userId': user.uid,
      'userName': userName,
      'isResolved': false,
      'status': 'open',
      'approvalStatus': 'pending',
    });

    batch.set(_firestore.collection('identity_verifications').doc(docRef.id), {
      'itemId': docRef.id,
      'userId': user.uid,
      'fullName': fullName,
      'email': user.email ?? '',
      'studentIdName': record['student_id_name'] ?? '',
      'studentIdImageUrl': record['student_id_image_url'],
      'studentIdImageKey': record['student_id_image_key'],
      'status': record['identity_status'] ?? 'pending',
      'submittedAt': FieldValue.serverTimestamp(),
    });

    batch.set(_firestore.collection('users').doc(user.uid), {
      'itemsReportedCount': FieldValue.increment(1),
    }, SetOptions(merge: true));
    await batch.commit();
  }
}
