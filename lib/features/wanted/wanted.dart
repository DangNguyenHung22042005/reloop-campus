import 'package:cloud_firestore/cloud_firestore.dart';

import '../campus/campus_point.dart';
import '../marketplace/domain/listing_search.dart';
import '../marketplace/domain/marketplace_models.dart';

const needs = {
  ExchangeMode.sell: 'Mua',
  ExchangeMode.giveAway: 'Xin',
  ExchangeMode.swap: 'Đổi',
  ExchangeMode.borrow: 'Mượn',
};

class Want {
  Want(this.id, Map<String, dynamic> data)
    : owner = data['owner'],
      title = data['title'],
      details = data['details'],
      category = data['category'],
      mode = ExchangeMode.values.byName(data['mode']),
      budget = data['budget'],
      rev = (data['rev'] as num).toInt(),
      expires = (data['expires'] as Timestamp).toDate(),
      status = data['status'],
      point = CampusPoint.decode(data['point'], data['place'])!,
      at = (data['at'] as Timestamp?)?.toDate() ?? DateTime.now();
  final String id, owner, title, details, category, status;
  final int rev, budget;
  final ExchangeMode mode;
  final CampusPoint point;
  final DateTime expires, at;
  bool get active => status == 'open' && expires.isAfter(DateTime.now());
  String get label => switch (status) {
    'found' => 'Đã tìm được',
    'closed' => 'Đã đóng',
    _ => active ? 'Đang tìm' : 'Hết hạn',
  };
  String get limit => budget == 0 ? 'Thỏa thuận' : 'Tối đa $budget đ';
  bool accepts(Listing item) =>
      active &&
      item.seller.id != owner &&
      item.published &&
      item.status == ListingStatus.active &&
      item.hold == null &&
      item.category == category &&
      item.exchangeModes.firstOrNull == mode &&
      (budget == 0 || item.price != null && item.price! <= budget);
  bool matches(Listing item) {
    if (!accepts(item)) return false;
    final words = normalizeSearch(title)
        .split(' ')
        .where(
          (w) =>
              w.length > 1 &&
              !const {
                'can',
                'tim',
                'mua',
                'xin',
                'doi',
                'muon',
                'mot',
                'chiec',
                'cai',
              }.contains(w),
        )
        .toSet();
    final tokens = normalizeSearch(item.title).split(' ').toSet();
    return words.isNotEmpty &&
        words.intersection(tokens).length >= (words.length > 1 ? 2 : 1);
  }
}

typedef RowData = Map<String, dynamic>;

class WantedStore {
  WantedStore(this.uid);
  final String uid;
  final board = FirebaseFirestore.instance.collection('wanted');
  final suggestions = FirebaseFirestore.instance.collection(
    'wantedSuggestions',
  );
  Stream<List<Want>> watch({bool mine = false, bool open = false}) {
    Query<RowData> q = board;
    if (mine) q = q.where('owner', isEqualTo: uid);
    if (open) q = q.where('status', isEqualTo: 'open');
    return q.snapshots().map(
      (s) =>
          s.docs.map((d) => Want(d.id, d.data())).toList()
            ..sort((a, b) => b.at.compareTo(a.at)),
    );
  }

  Stream<List<RowData>> offers(bool incoming) => suggestions
      .where(incoming ? 'recipient' : 'seller', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()).toList());
  Future<void> suggest(Want w, Listing item) =>
      suggestions.doc('${w.id}_${uid}_${item.id}').set({
        'want': w.id,
        'seller': uid,
        'recipient': w.owner,
        'listing': item.id,
        'rev': w.rev,
        'at': FieldValue.serverTimestamp(),
      });
  Future<void> close(Want w, String status) => board.doc(w.id).update({
    'status': status,
    'rev': w.rev + 1,
    'at': FieldValue.serverTimestamp(),
  });
  Future<void> save(String id, Want? old, RowData fields) {
    final data = {
      ...fields,
      'rev': (old?.rev ?? 0) + 1,
      'at': FieldValue.serverTimestamp(),
    };
    if (old != null) return board.doc(id).update(data);
    return board.doc(id).set({
      ...data,
      'owner': uid,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

Set<String> proposed(Want w, List<RowData> offers) => {
  for (final o in offers)
    if (o['want'] == w.id && o['rev'] == w.rev)
      '${o['seller']}/${o['listing']}',
};
String itemKey(Listing l) => '${l.seller.id}/${l.id}';
