import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/feed/data/models/item_model.dart';
import 'package:my_app/firebase_options.dart';

void main() {
  test('Firebase options match shared richtrieve project for Web and Android', () {
    expect(DefaultFirebaseOptions.web.projectId, 'richtrieve');
    expect(
      DefaultFirebaseOptions.web.appId,
      '1:307111588221:web:578cb9e33e3e0626935c14',
    );
    expect(
      DefaultFirebaseOptions.web.storageBucket,
      'richtrieve.firebasestorage.app',
    );
    expect(DefaultFirebaseOptions.web.authDomain, 'richtrieve.firebaseapp.com');

    expect(DefaultFirebaseOptions.android.projectId, 'richtrieve');
    expect(
      DefaultFirebaseOptions.android.appId,
      '1:307111588221:android:7962b6ff2f172a10935c14',
    );
    expect(
      DefaultFirebaseOptions.android.storageBucket,
      'richtrieve.firebasestorage.app',
    );
    expect(
      DefaultFirebaseOptions.android.messagingSenderId,
      DefaultFirebaseOptions.web.messagingSenderId,
    );
  });

  test('ItemModel parses Firestore Timestamp and submission fields', () {
    final now = DateTime(2026, 12, 12, 18, 30);
    final item = ItemModel.fromJson({
      'id': 'item_123',
      'title': 'Blue Backpack',
      'description': 'Left near library entrance',
      'category': 'Bags',
      'is_lost': true,
      'image_url': 'https://firebasestorage.googleapis.com/example.jpg',
      'location': 'Richwell Colleges Library',
      'latitude': 14.8833,
      'longitude': 120.8667,
      'reportedAt': Timestamp.fromDate(now),
      'userId': 'uid_1',
      'full_name': 'Jane Doe',
      'status': 'pending',
    });

    expect(item.id, 'item_123');
    expect(item.type, ItemType.lost);
    expect(item.locationName, 'Richwell Colleges Library');
    expect(item.imageUrl, 'https://firebasestorage.googleapis.com/example.jpg');
    expect(item.userName, 'Jane Doe');
    expect(item.reportedAt, now);
    expect(item.isResolved, isFalse);
  });
}
