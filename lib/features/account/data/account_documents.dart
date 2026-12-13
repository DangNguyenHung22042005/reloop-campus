import 'package:cloud_firestore/cloud_firestore.dart';

class AccountDocuments {
  AccountDocuments(String uid, {FirebaseFirestore? firestore})
    : _user = (firestore ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(uid);

  final DocumentReference<Map<String, dynamic>> _user;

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

  Future<void> backfillAppointment(String id, Map<String, dynamic> data) async {
    final document = _user.collection('appointments').doc(id);
    await _user.firestore.runTransaction((transaction) async {
      if (!(await transaction.get(document)).exists) {
        transaction.set(document, data);
      }
    }, timeout: const Duration(seconds: 12));
  }
}
