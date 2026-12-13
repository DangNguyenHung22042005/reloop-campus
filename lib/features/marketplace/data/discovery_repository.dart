import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/discovery.dart';

typedef HistorySnapshot = ({Discovery history, Timestamp since});

class DiscoveryRepository {
  DiscoveryRepository(String uid, {FirebaseFirestore? firestore})
    : db = firestore ?? FirebaseFirestore.instance,
      _uid = uid;
  final String _uid;
  final FirebaseFirestore db;
  late final _home = db
      .collection('users')
      .doc(_uid)
      .collection('discovery')
      .doc('home');

  Map<String, dynamic> _empty(bool enabled) => {
    'enabled': enabled,
    'events': [],
    'since': FieldValue.serverTimestamp(),
    'at': FieldValue.serverTimestamp(),
  };
  Discovery _decode(Map<String, dynamic> data) => Discovery(
    enabled: data['enabled'],
    events: [
      for (final row in data['events'])
        Activity.fromMap(Map<String, dynamic>.from(row)),
    ],
  );

  Stream<HistorySnapshot> watch() async* {
    await for (final snap in _home.snapshots(includeMetadataChanges: true)) {
      if (snap.metadata.isFromCache || snap.metadata.hasPendingWrites) continue;
      final data = snap.data();
      if (data == null) {
        await db.runTransaction((tx) async {
          if (!(await tx.get(_home)).exists) tx.set(_home, _empty(true));
        });
        continue;
      }
      yield (history: _decode(data), since: data['since'] as Timestamp);
    }
  }

  Stream<Map<String, int>> popular() => db
      .collection('interest')
      .orderBy('count', descending: true)
      .snapshots()
      .map((s) => {for (final row in s.docs) row.id: row.get('count') as int});

  Future<void> reset(bool enabled, Timestamp since) =>
      db.runTransaction<void>((tx) async {
        final current = await tx.get(_home);
        if (current.data()?['since'] != since) {
          throw StateError('Tùy chọn đã thay đổi');
        }
        tx.set(_home, _empty(enabled));
      });

  Future<void> record(Activity event, Timestamp since, {String? seller}) =>
      db.runTransaction<void>((tx) async {
        final data = (await tx.get(_home)).data();
        if (data == null || data['since'] != since || data['enabled'] != true) {
          return;
        }
        final previous = _decode(data);
        final updated = previous.record(event);
        if (updated == previous) return;
        final countView =
            event.kind == Signal.view &&
            seller != null &&
            seller != _uid &&
            !previous.events.any(
              (e) =>
                  e.kind == Signal.view &&
                  e.id == event.id &&
                  event.at.difference(e.at) < const Duration(days: 1),
            );
        if (countView) {
          final item = await tx.get(
            db
                .collection('users')
                .doc(seller)
                .collection('ownedListings')
                .doc(event.id),
          );
          if (item.data()?['published'] != true) return;
          tx.set(db.collection('interest').doc(event.id), {
            'seller': seller,
            'count': FieldValue.increment(1),
            'at': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
        tx.update(_home, {
          'events': updated.events.map((e) => e.toMap()).toList(),
          'at': FieldValue.serverTimestamp(),
        });
      });
}
