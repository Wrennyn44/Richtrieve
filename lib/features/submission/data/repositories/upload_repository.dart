import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart' show XFile;

abstract class UploadRepository {
  Future<String> uploadImage(
    String filePath, {
    Uint8List? bytes,
    String? fileName,
  });

  Future<String> uploadStudentId({
    required String filePath,
    Uint8List? bytes,
    required String fileName,
  });

  Future<void> submitItem(Map<String, dynamic> record);
}

class FirebaseUploadRepository implements UploadRepository {
  final FirebaseStorage _storage;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirebaseUploadRepository({
    FirebaseStorage? storage,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _storage = storage ?? FirebaseStorage.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  String _contentTypeForName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  String _sanitizeFileName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'upload.jpg';
    return trimmed.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  Future<String> _uploadBytesOrPath({
    required String folder,
    required String filePath,
    required Uint8List? bytes,
    required String fileName,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before uploading report images.');
    }
    final data = bytes ?? await XFile(filePath).readAsBytes();
    final safeName = _sanitizeFileName(fileName);
    final path =
        '$folder/${user.uid}/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    final ref = _storage.ref(path);
    await ref.putData(
      data,
      SettableMetadata(contentType: _contentTypeForName(safeName)),
    );
    return ref.getDownloadURL();
  }

  @override
  Future<String> uploadImage(
    String filePath, {
    Uint8List? bytes,
    String? fileName,
  }) {
    return _uploadBytesOrPath(
      folder: 'items',
      filePath: filePath,
      bytes: bytes,
      fileName: fileName ?? 'item_photo.jpg',
    );
  }

  @override
  Future<String> uploadStudentId({
    required String filePath,
    Uint8List? bytes,
    required String fileName,
  }) {
    return _uploadBytesOrPath(
      folder: 'student_ids',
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

class FakeUploadRepository implements UploadRepository {
  @override
  Future<String> uploadImage(
    String filePath, {
    Uint8List? bytes,
    String? fileName,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return 'https://images.example.com/mock_image.jpg';
  }

  @override
  Future<String> uploadStudentId({
    required String filePath,
    Uint8List? bytes,
    required String fileName,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return 'https://images.example.com/mock_student_id.jpg';
  }

  @override
  Future<void> submitItem(Map<String, dynamic> record) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}
