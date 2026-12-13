import 'package:cloud_firestore/cloud_firestore.dart';

import 'deal_repository.dart';

class Impact {
  Impact(Iterable<Deal> rows)
    : items = {
        for (final d in rows)
          if (d.state.success) d.id: d,
      }.values.toList();
  final List<Deal> items;
  static const badges = {
    1: 'Khởi đầu xanh',
    5: 'Trao đều tay',
    6: 'Vòng đời mới',
    10: 'Lan tỏa xanh',
  };
  Impact month(DateTime date) => Impact(
    items.where((d) {
      final day = d.date('at')!;
      return date.year == day.year && date.month == day.month;
    }),
  );
  List<int> weeks(DateTime date) {
    final counts = List.filled(
      (DateTime(date.year, date.month + 1, 0).day + 6) ~/ 7,
      0,
    );
    for (final d in month(date).items) {
      counts[(d.date('at')!.day - 1) ~/ 7]++;
    }
    return counts;
  }
}

String averageStars(Iterable<int> ratings) => ratings.isEmpty
    ? 'Chưa có đánh giá'
    : '${(ratings.reduce((a, b) => a + b) / ratings.length).toStringAsFixed(1).replaceAll('.', ',')}/5 · ${ratings.length} đánh giá';

class Community {
  Community(this.uid, {this.firestore});
  final FirebaseFirestore? firestore;
  final String uid;
  FirebaseFirestore get db => firestore ?? FirebaseFirestore.instance;
  Stream<List<Fields>> rows(Query<Fields> query) => query
      .snapshots(includeMetadataChanges: true)
      .where((snapshot) => !snapshot.metadata.hasPendingWrites)
      .map((s) => s.docs.map((d) => d.data()).toList());
  Stream<List<Fields>> reviews({required bool sent}) => rows(
    db.collection('reviews').where(sent ? 'author' : 'target', isEqualTo: uid),
  );
  Stream<List<Fields>> tickets() =>
      rows(db.collection('reports').where('reporterId', isEqualTo: uid)).map(
        (rows) =>
            rows
                .where((r) => ['deal', 'support'].contains(r['targetType']))
                .toList()
              ..sort(
                (a, b) =>
                    (b['createdAt'] as Timestamp).compareTo(a['createdAt']),
              ),
      );
  Stream<List<Fields>> scores() =>
      rows(db.collection('publicProfiles').doc(uid).collection('scores'));
  Future<void> review(Deal deal, int stars, String note) async {
    if (!deal.state.success ||
        ![deal.buyer, deal.seller].contains(uid) ||
        stars < 1 ||
        stars > 5) {
      throw StateError('Invalid review');
    }
    final buyer = deal.buyer == uid;
    final peer = buyer ? deal.seller : deal.buyer;
    final ref = db
        .collection('reviews')
        .doc('${deal.id}_${buyer ? 'buyer' : 'seller'}');
    final batch = db.batch()
      ..set(ref, {
        'author': uid,
        'target': peer,
        'deal': deal.id,
        'stars': stars,
        'note': note.trim(),
        'at': FieldValue.serverTimestamp(),
      })
      ..set(
        db
            .collection('publicProfiles')
            .doc(peer)
            .collection('scores')
            .doc(deal.id),
        {'stars': stars},
      );
    await batch.commit().timeout(const Duration(seconds: 15));
  }

  String ticketId() => db.collection('reports').doc().id;
  Future<void> submit(
    String id,
    String details, {
    String? deal,
    String reason = 'other',
  }) => db
      .collection('reports')
      .doc(id)
      .set({
        'reporterId': uid,
        'targetType': deal == null ? 'support' : 'deal',
        'targetId': deal ?? uid,
        'reason': reason,
        'details': details,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      })
      .timeout(const Duration(seconds: 15));
}
