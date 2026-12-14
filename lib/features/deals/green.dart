import 'package:cloud_firestore/cloud_firestore.dart';

import 'deal_repository.dart';
import '../marketplace/domain/marketplace_models.dart';

class GreenProgress {
  GreenProgress(this.uid, Iterable<Deal> rows)
    : credits = {
        for (final d in rows)
          if (award(uid, d) > 0) d.id: d,
      };
  final String uid;
  final Map<String, Deal> credits;
  static const levels = {
    0: 'Mầm xanh',
    50: 'Chồi non',
    150: 'Người sống xanh',
    300: 'Chiến binh xanh',
    600: 'Đại sứ ReLoop',
  };
  static int award(String uid, Deal d) {
    if (uid != d.buyer && uid != d.seller) return 0;
    if (d.mode == ExchangeMode.borrow) {
      return d.state == DealState.returned && uid == d.seller ? 15 : 0;
    }
    if (d.state != DealState.completed) return 0;
    return switch (d.mode) {
      ExchangeMode.sell => 10,
      ExchangeMode.swap => 15,
      ExchangeMode.giveAway when uid == d.seller => 25,
      _ => 0,
    };
  }

  int get points => credits.values.fold(0, (n, d) => n + award(uid, d));
  int get floor => levels.keys.lastWhere((k) => k <= points);
  int? get next => levels.keys.where((k) => k > points).firstOrNull;
  String get level => levels[floor]!;
  double get progress => next == null ? 1 : (points - floor) / (next! - floor);
  int monthPoints(DateTime date) => credits.values
      .where((d) {
        final day = d.date('at')!;
        return day.year == date.year && day.month == date.month;
      })
      .fold(0, (n, d) => n + award(uid, d));
}

class GreenBoard {
  GreenBoard(this.uid, this.db);
  final String uid;
  final FirebaseFirestore db;
  DocumentReference<Fields> get account => db.collection('green').doc(uid);
  CollectionReference<Fields> get board => db.collection('greenBoard');
  Stream<Fields> settings() => account
      .snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites)
      .map((s) => s.data() ?? empty);
  static const Fields empty = {
    'points': 0,
    'last': '',
    'entry': '',
    'label': '',
  };
  Stream<List<Fields>> leaders() => board
      .orderBy('points', descending: true)
      .snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites)
      .map((s) {
        if (s.metadata.isFromCache) {
          throw StateError('Cần kết nối để xem xếp hạng');
        }
        return s;
      })
      .map(
        (s) => [
          for (final doc in s.docs) {...doc.data(), 'entry': doc.id},
        ],
      );

  void _publish(Transaction tx, Fields data) {
    tx.set(account, data);
    if (data['entry'] != '') {
      tx.set(board.doc(data['entry']), {
        'points': data['points'],
        'label': data['label'],
      });
    }
  }

  // Null withdraws. Empty label means anonymous. Rotate the public key on every change.
  Future<void> participate(String? label) async {
    final key = label == null ? '' : board.doc().id;
    await db.runTransaction<void>((tx) async {
      final current = (await tx.get(account)).data() ?? empty;
      if (current['entry'] != '') tx.delete(board.doc(current['entry']));
      _publish(tx, {...current, 'entry': key, 'label': label ?? ''});
    });
  }

  // The deal stream may replay old snapshots or arrive concurrently on two devices.
  Future<void> reconcile(GreenProgress progress) async {
    if (progress.uid != uid) throw StateError('Sai tài khoản');
    if (progress.credits.isEmpty) return;
    const server = GetOptions(source: Source.server);
    final saved = (await account.get(server)).data();
    if (saved?['points'] == progress.points) return;
    final receipts = account.collection('receipts');
    final seen = (await receipts.get(server)).docs.map((d) => d.id).toSet();
    for (final d in progress.credits.values.where(
      (e) => !seen.contains(e.id),
    )) {
      final ref = receipts.doc(d.id);
      await db.runTransaction<void>((tx) async {
        if ((await tx.get(ref)).exists) return;
        final current = (await tx.get(account)).data() ?? empty;
        final delta = GreenProgress.award(uid, d);
        tx.set(ref, {'points': delta});
        _publish(tx, {
          ...current,
          'points': current['points'] + delta,
          'last': d.id,
        });
      });
    }
  }
}
