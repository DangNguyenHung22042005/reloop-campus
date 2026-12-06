import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../domain/account_profile.dart';
import '../domain/account_profile_repository.dart';

class FirebaseAccountProfileRepository implements AccountProfileRepository {
  FirebaseAccountProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  @override
  Future<AccountProfile?> load(String uid) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(uid)
        .get()
        .timeout(const Duration(seconds: 20));
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return AccountProfile(
      displayName: _string(data['displayName'], fallback: 'Sinh viên ReLoop'),
      university: _string(data['university']),
      dorm: _string(data['dorm']),
      bio: _string(data['bio']),
      avatarUrl: _string(data['avatarUrl']),
    );
  }

  @override
  Future<void> save(String uid, AccountProfile profile) async {
    final reference = _firestore.collection('users').doc(uid);
    final existing = await reference.get().timeout(const Duration(seconds: 20));
    final data = <String, Object>{
      'displayName': profile.displayName,
      'university': profile.university,
      'dorm': profile.dorm,
      'bio': profile.bio,
      'avatarUrl': profile.avatarUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final existingData = existing.data();
    if (!existing.exists || existingData?['createdAt'] == null) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    await reference
        .set(data, SetOptions(merge: true))
        .timeout(const Duration(seconds: 20));
  }

  @override
  Future<String> uploadAvatar(String uid, String localPath) async {
    final file = File(localPath);
    if (!await file.exists()) {
      throw StateError('Không tìm thấy ảnh đại diện đã chọn.');
    }
    final extension = _extension(localPath);
    final reference = _storage.ref().child(
      'users/$uid/avatar/avatar-${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await reference
        .putFile(file, SettableMetadata(contentType: 'image/$extension'))
        .timeout(const Duration(seconds: 45));
    return reference.getDownloadURL().timeout(const Duration(seconds: 20));
  }

  static String _string(Object? value, {String fallback = ''}) =>
      value is String ? value : fallback;

  static String _extension(String path) {
    final name = path.toLowerCase();
    if (name.endsWith('.png')) return 'png';
    if (name.endsWith('.webp')) return 'webp';
    return 'jpeg';
  }
}
