import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/photo_uploader.dart';

import '../domain/account_profile.dart';
import '../domain/account_profile_repository.dart';

class FirebaseAccountProfileRepository implements AccountProfileRepository {
  FirebaseAccountProfileRepository({
    FirebaseFirestore? firestore,
    this.uploader = const PhotoUploader(),
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  final PhotoUploader uploader;

  @override
  Future<AccountProfile?> load(String uid) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 20));
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return AccountProfile(
      displayName: _string(data['displayName'], fallback: 'Sinh viên ReLoop'),
      university: _string(data['university']),
      dorm: _string(data['dorm']),
      bio: _string(data['bio']),
      avatarUrl: _string(data['avatarUrl']),
      showName: data['showName'] != false,
      showSchool: data['showSchool'] == true,
      showAvatar: data['showAvatar'] != false,
    );
  }

  Future<PublicAccountProfile?> loadPublic(String uid) async {
    final profile = await _firestore
        .collection('publicProfiles')
        .doc(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 12));
    final data = profile.data();
    if (data == null) return null;
    return PublicAccountProfile(
      displayName: _string(data['displayName'], fallback: 'Thành viên ReLoop'),
      avatarUrl: _string(data['avatarUrl']),
      university: _string(data['university']),
      studentVerified: data['studentVerified'] == true,
    );
  }

  Future<bool> ensurePublic(String uid, AccountProfile profile) async {
    final current = await loadPublic(uid);
    if (current != null) return current.studentVerified;
    await _writeProfile(uid, profile, seedOnly: true);
    return false;
  }

  @override
  Future<void> save(String uid, AccountProfile profile) =>
      _writeProfile(uid, profile);

  Future<void> _writeProfile(
    String uid,
    AccountProfile profile, {
    bool seedOnly = false,
  }) async {
    final reference = _firestore.collection('users').doc(uid);
    final publicReference = _firestore.collection('publicProfiles').doc(uid);
    await _firestore.runTransaction((transaction) async {
      final existingData = (await transaction.get(reference)).data();
      if (seedOnly && (await transaction.get(publicReference)).exists) return;
      final data = <String, Object>{
        'displayName': profile.displayName,
        'university': profile.university,
        'dorm': profile.dorm,
        'bio': profile.bio,
        'avatarUrl': profile.avatarUrl,
        'showName': profile.showName,
        'showSchool': profile.showSchool,
        'showAvatar': profile.showAvatar,
      };
      if (seedOnly && existingData != null) {
        for (final key in data.keys.toList()) {
          final value = existingData[key];
          if (value != null) data[key] = value;
        }
      }
      transaction.set(reference, {
        ...data,
        'createdAt': existingData?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(publicReference, {
        'displayName': data['showName'] == true
            ? data['displayName']
            : 'Thành viên ReLoop',
        'university': data['showSchool'] == true ? data['university'] : '',
        'avatarUrl': data['showAvatar'] == true ? data['avatarUrl'] : '',
      }, SetOptions(merge: true));
    }, timeout: const Duration(seconds: 15));
  }

  @override
  Future<String> uploadAvatar(String uid, String localPath) =>
      uploader.upload(uid, localPath, PhotoKind.avatar);

  static String _string(Object? value, {String fallback = ''}) =>
      value is String ? value : fallback;
}
