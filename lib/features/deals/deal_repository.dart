import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'community.dart';

import '../marketplace/domain/marketplace_models.dart';

typedef Fields = Map<String, dynamic>;

enum DealState {
  offered('Đã gửi đề nghị'),
  counter('Đã trả giá'),
  accepted('Đã giữ món'),
  proposed('Đề xuất lịch hẹn'),
  scheduled('Đã chốt lịch'),
  handed('Đã giao · chờ nhận'),
  borrowed('Đang mượn'),
  returning('Đã trả · chờ xác nhận'),
  returned('Đã nhận lại'),
  completed('Hoàn tất giao nhận'),
  cancelled('Đã hủy lịch'),
  withdrawn('Đã rút đề nghị'),
  rejected('Đã từ chối');

  const DealState(this.label);
  final String label;
  bool get pending => this == offered || this == counter;
  bool get success => this == completed || this == returned;
  bool get ended =>
      success || this == cancelled || this == withdrawn || this == rejected;
}

class Deal {
  const Deal(this.id, this.data);
  final String id;
  final Fields data;
  String get title => data['title'];
  String get buyer => data['members'][0];
  String get seller => data['members'][1];
  String get actor => data['actor'];
  int get rev => data['rev'];
  DealState get state => DealState.values.byName(data['state']);
  ExchangeMode get mode => ExchangeMode.values.byName(data['mode']);
  DateTime? date(String key) => (data[key] as Timestamp?)?.toDate();
  String get terms => switch (mode) {
    ExchangeMode.sell => '${money(data['price'])} · Tiền mặt khi gặp',
    ExchangeMode.swap => 'Đổi · ${data['note']}',
    ExchangeMode.giveAway => 'Tặng · Miễn phí',
    ExchangeMode.borrow => 'Mượn · Trả trước ${dateLabel(date('due')!)}',
  };
  List<DealState> actions(String uid) {
    if (uid != buyer && uid != seller) return [];
    final owner = uid == seller;
    final other = uid != actor;
    if (state.pending) {
      return other
          ? [
              DealState.accepted,
              if (mode != ExchangeMode.giveAway) DealState.counter,
              DealState.rejected,
            ]
          : [DealState.withdrawn];
    }
    return switch (state) {
      DealState.accepted => [DealState.proposed, DealState.cancelled],
      DealState.proposed => [
        if (other) DealState.scheduled,
        DealState.proposed,
        DealState.cancelled,
      ],
      DealState.scheduled => [
        if (owner) DealState.handed,
        DealState.proposed,
        DealState.cancelled,
      ],
      DealState.handed when !owner => [
        mode == ExchangeMode.borrow ? DealState.borrowed : DealState.completed,
      ],
      DealState.borrowed when !owner => [DealState.returning],
      DealState.returning when owner => [DealState.returned],
      _ => [],
    };
  }
}

String money(int price) =>
    '${price.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.')}đ';
String dateLabel(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year} · ${two(date.hour)}:${two(date.minute)}';
}

class HandoffTicket {
  const HandoffTicket(this.code, this.issued);
  final String code;
  final DateTime issued;
  static const prefix = 'reloop:handoff:1:';
  String get payload => '$prefix$code';
  static String? parse(String raw) {
    if (!raw.startsWith(prefix)) return null;
    final value = raw.substring(prefix.length);
    return RegExp(r'^[0-9a-f]{48}$').hasMatch(value) ? value : null;
  }

  int remaining(DateTime now) => 120 - now.difference(issued).inSeconds;
}

class DealRepository {
  DealRepository(this.uid, {FirebaseFirestore? firestore})
    : db = firestore ?? FirebaseFirestore.instance;
  final String uid;
  final FirebaseFirestore db;
  late final community = Community(uid, firestore: db);
  CollectionReference<Fields> get deals => db.collection('deals');
  DocumentReference<Fields> _item(String seller, String listing) => db
      .collection('users')
      .doc(seller)
      .collection('ownedListings')
      .doc(listing);
  String newId() => deals.doc().id;
  Future<Fields?> person(String id) async =>
      (await db.collection('publicProfiles').doc(id).get()).data();
  Stream<List<Deal>> inbox() => deals
      .where('members', arrayContains: uid)
      .snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites)
      .map(
        (s) =>
            s.docs.map((d) => Deal(d.id, d.data())).toList()
              ..sort((a, b) => b.date('at')!.compareTo(a.date('at')!)),
      );
  Stream<Deal> watch(String id) => deals
      .doc(id)
      .snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites && s.exists)
      .map((d) => Deal(id, d.data()!));
  Stream<List<Deal>> events(String id) => deals
      .doc(id)
      .collection('events')
      .orderBy('rev', descending: true)
      .snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites)
      .map((s) => s.docs.map((d) => Deal(id, d.data())).toList());

  Future<HandoffTicket> issueQr(Deal d) async {
    if (uid != d.seller || d.state != DealState.handed) {
      throw StateError('Chưa thể tạo mã.');
    }
    final random = Random.secure();
    final code = List.generate(
      24,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final ref = deals.doc(d.id);
    final data = {'at': FieldValue.serverTimestamp(), 'rev': d.rev};
    final batch = db.batch()
      ..set(ref.collection('handoff').doc('current'), {...data, 'code': code})
      ..set(ref.collection('tickets').doc(code), data);
    await batch.commit().timeout(const Duration(seconds: 15));
    return checkQr(d, HandoffTicket.prefix + code);
  }

  Future<HandoffTicket> checkQr(Deal d, String raw) async {
    final code = HandoffTicket.parse(raw);
    if (code == null) throw const FormatException();
    final ticket = await deals
        .doc(d.id)
        .collection('tickets')
        .doc(code)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 12));
    final data = ticket.data();
    if (data == null || data['rev'] != d.rev) throw const FormatException();
    return HandoffTicket(code, (data['at'] as Timestamp).toDate());
  }

  Future<void> offer(String id, Listing item, Fields terms) async {
    final seller = item.seller.id;
    final current =
        (await _item(seller, item.id)
                .get(const GetOptions(source: Source.server))
                .timeout(const Duration(seconds: 12)))
            .data();
    if (current == null ||
        current['published'] != true ||
        current['price'] != item.price ||
        current['title'] != item.title ||
        current['coverUrl'] != item.imageUrls.first ||
        current['exchangeModes'][0] != item.exchangeModes.first.name) {
      throw StateError('Tin đã thay đổi. Hãy mở lại tin.');
    }
    await _commit(
      id,
      {
        'listing': item.id,
        'title': item.title,
        'image': item.imageUrls.first,
        'version': current['updatedAt'],
        'members': [uid, seller],
        'mode': item.exchangeModes.first.name,
        'payment': item.exchangeModes.first == ExchangeMode.sell
            ? 'cash'
            : 'none',
        'place': '',
        'meeting': null,
        ...terms,
      },
      DealState.offered,
      1,
    );
  }

  Future<void> act(Deal d, DealState next, [Fields changes = const {}]) async {
    if (!d.actions(uid).contains(next)) {
      throw StateError('Không đúng lượt phản hồi.');
    }
    await _commit(d.id, {...d.data, ...changes}, next, d.rev + 1);
  }

  // Rules compare rev with the current revision and require all related writes.
  Future<void> _commit(
    String id,
    Fields fields,
    DealState next,
    int rev,
  ) async {
    final ref = deals.doc(id);
    final receipt = ref.collection('events').doc();
    final data = {
      ...fields,
      'actor': uid,
      'rev': rev,
      'event': receipt.id,
      'state': next.name,
      'at': FieldValue.serverTimestamp(),
    };
    final batch = db.batch()
      ..set(ref, data)
      ..set(receipt, data);
    if ([
      DealState.accepted,
      DealState.completed,
      DealState.cancelled,
      DealState.returned,
    ].contains(next)) {
      final lock = next == DealState.accepted;
      final sold = next == DealState.completed;
      batch.update(_item(fields['members'][1], fields['listing']), {
        'hold': lock ? id : FieldValue.delete(),
        'published': !lock && !sold,
        'status': lock
            ? 'hidden'
            : sold
            ? 'sold'
            : 'active',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit().timeout(const Duration(seconds: 20));
  }
}
