import 'package:cloud_firestore/cloud_firestore.dart';

class AccountDocuments {
  AccountDocuments(String uid, {FirebaseFirestore? firestore})
    : _user = (firestore ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(uid);

  final DocumentReference<Map<String, dynamic>> _user;

  Stream<List<Map<String, dynamic>>> watchMine() => _user
      .collection('ownedListings')
      .snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites && !s.metadata.isFromCache)
      .map((s) => s.docs.map((d) => {...d.data(), 'id': d.id}).toList());

  Stream<List<Map<String, dynamic>>> watchPublished(int limit) => _user
      .firestore
      .collectionGroup('ownedListings')
      .where('published', isEqualTo: true)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites && !s.metadata.isFromCache)
      .map((s) => s.docs.map((d) => {...d.data(), 'id': d.id}).toList());

  Future<List<String>> savedIds() async {
    final rows = await _user
        .collection('savedListings')
        .orderBy('savedAt', descending: true)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 12));
    return rows.docs.map((d) => d.id).toList();
  }

  Future<Map<String, dynamic>> publicSeller(String uid) async =>
      (await _user.firestore
              .collection('publicProfiles')
              .doc(uid)
              .get()
              .timeout(const Duration(seconds: 8)))
          .data() ??
      {};

  Future<List<Map<String, dynamic>>> read(String collection) async =>
      (await _user
              .collection(collection)
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 12)))
          .docs
          .map((entry) => {'id': entry.id, ...entry.data()})
          .toList();

  Future<void> write(String collection, String id, Map<String, dynamic> data) =>
      _user
          .collection(collection)
          .doc(id)
          .set(data)
          .timeout(const Duration(seconds: 15));

  Future<void> delete(String collection, String id) => _user
      .collection(collection)
      .doc(id)
      .delete()
      .timeout(const Duration(seconds: 15));

  Future<void> saveMeeting(String id, Map<String, dynamic> data) async {
    final batch = _user.firestore.batch();
    batch.set(_user.collection('appointments').doc(id), data);
    final dest = _user.firestore
        .collection('users')
        .doc(data['sellerUid'] as String)
        .collection('meetingAlerts')
        .doc('${_user.id}_$id');
    batch.set(dest, {
      'buyer': _user.id,
      'appointment': id,
      'at': FieldValue.serverTimestamp(),
      for (final key in ['listing', 'when', 'location', 'status'])
        key: data[key],
    });
    await batch.commit().timeout(const Duration(seconds: 15));
  }

  Future<void> backfillAppointment(String id, Map<String, dynamic> data) async {
    final document = _user.collection('appointments').doc(id);
    await _user.firestore.runTransaction((transaction) async {
      if (!(await transaction.get(document)).exists) {
        transaction.set(document, data);
      }
    }, timeout: const Duration(seconds: 12));
  }
}
