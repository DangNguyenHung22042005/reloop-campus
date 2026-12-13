import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

import '../../marketplace/domain/marketplace_models.dart';
import '../domain/messaging_models.dart';
import 'messaging_store.dart';

typedef _Data = Map<String, dynamic>;

class CloudMessagingStore extends MessagingStore {
  CloudMessagingStore(super.currentUserId, {FirebaseFirestore? firestore})
    : db = firestore ?? FirebaseFirestore.instance,
      super.empty() {
    reconnect();
  }
  final FirebaseFirestore db;
  CollectionReference<_Data> get _chats => db.collection('chats');
  DocumentReference<_Data> get _me => db.collection('users').doc(currentUserId);
  final _subscriptions = <StreamSubscription>[];
  final _profiles = <String, Seller>{};
  final _loading = <String>{};
  final _blocked = <String>{};
  final _prefs = <String, _Data>{};
  final _meta = <String, _Data>{};
  final _history = <String, List<ChatMessage>>{};
  final _outbox = <String, ChatMessage>{};
  final _windows = <String, int>{};
  final _listeners = <String, StreamSubscription>{};
  final _hasMore = <String>{};
  final _views = <String, int>{};
  bool _closed = false;
  static const pageSize = 30;
  @override
  bool publishedRoom(String id) => _meta.containsKey(id);
  final _alertTimes = <String, Timestamp>{};
  bool _meetingsReady = false;
  bool _ready = false;
  bool _havePrefs = false;
  bool _haveBlocks = false;

  @override
  void notifyListeners() {
    if (!_closed) super.notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    for (final sub in [..._subscriptions, ..._listeners.values]) {
      sub.cancel();
    }
    super.dispose();
  }

  void _fail(Object e) {
    error = 'Chưa đồng bộ được trò chuyện.';
    notifyListeners();
  }

  @override
  void reconnect() {
    error = null;
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    void listen(
      Query<_Data> query,
      void Function(List<QueryDocumentSnapshot<_Data>>) update,
    ) {
      _subscriptions.add(
        query.snapshots(includeMetadataChanges: true).listen((snap) {
          if (_closed || snap.metadata.hasPendingWrites) return;
          update(snap.docs);
          _refresh();
        }, onError: _fail),
      );
    }

    _subscriptions.add(
      _me
          .collection('meetingAlerts')
          .snapshots(includeMetadataChanges: true)
          .listen((snapshot) {
            if (_closed ||
                snapshot.metadata.isFromCache ||
                snapshot.metadata.hasPendingWrites) {
              return;
            }
            for (final doc in snapshot.docs) {
              final d = doc.data();
              final at = d['at'] as Timestamp;
              if (_meetingsReady && _alertTimes[doc.id] != at) {
                final label = switch (d['status']) {
                  'cancelled' => 'Lịch hẹn đã hủy',
                  'completed' => 'Lịch hẹn đã hoàn tất',
                  _ => 'Có đề xuất lịch hẹn mới',
                };
                notices.value = null;
                notices.value = (
                  kind: d['status'] == 'completed'
                      ? NoticeKind.completed
                      : NoticeKind.meeting,
                  text: '$label · ${d['when']}',
                );
              }
              _alertTimes[doc.id] = at;
            }
            _meetingsReady = true;
          }, onError: _fail),
    );
    listen(_me.collection('blocks'), (docs) {
      _haveBlocks = true;
      _blocked
        ..clear()
        ..addAll(docs.map((d) => d.id));
    });
    listen(_me.collection('chatPrefs'), (docs) {
      _havePrefs = true;
      _prefs
        ..clear()
        ..addEntries(docs.map((d) => MapEntry(d.id, d.data())));
    });
    listen(_chats.where('members', arrayContains: currentUserId), (docs) {
      for (final d in docs) {
        final data = d.data();
        if (_ready &&
            _haveBlocks &&
            _havePrefs &&
            _meta[d.id]?['messageId'] != data['messageId'] &&
            data['sender'] != currentUserId &&
            !_blocked.contains(data['sender']) &&
            _prefs[d.id]?['muted'] != true &&
            !_views.containsKey(d.id)) {
          notices.value = null;
          notices.value = (
            kind: NoticeKind.message,
            text:
                'Tin nhắn mới · ${_profiles[data['sender']]?.displayName ?? 'Thành viên ReLoop'}',
          );
        }
        _meta[d.id] = data;
        final peer = _peer(d.data());
        if (!_profiles.containsKey(peer) && _loading.add(peer)) {
          unawaited(_profile(peer));
        }
        if (_views.containsKey(d.id) && !_listeners.containsKey(d.id)) {
          _listen(d.id);
        }
      }
      _ready = true;
    });
    for (final id in _views.keys) {
      if (_meta.containsKey(id)) _listen(id);
    }
  }

  String _peer(_Data data) =>
      (data['members'] as List).firstWhere((v) => v != currentUserId) as String;
  Future<void> _profile(String peer) async {
    try {
      final data =
          (await db.collection('publicProfiles').doc(peer).get()).data() ?? {};
      _profiles[peer] = _person(peer, data);
      _refresh();
    } catch (_) {
      _loading.remove(peer);
    }
  }

  Seller _person(String peer, _Data data) {
    final name = data['displayName'] as String? ?? '';
    return Seller(
      id: peer,
      displayName: name.isEmpty ? 'Thành viên ReLoop' : name,
      initials: name.isEmpty ? 'R' : name.characters.first,
      avatarUrl: data['avatarUrl'] ?? '',
      verified: data['studentVerified'] == true,
      university: data['university'] ?? '',
      memberSince: DateTime.now().year,
      rating: 0,
      transactionCount: 0,
      responseRate: 0,
    );
  }

  int _incoming(String id) {
    final d = _meta[id];
    if (d == null) return 0;
    return d[d['members'][0] == currentUserId ? 'sellerCount' : 'buyerCount']
        as int;
  }

  int _version(String id) => _meta[id] == null
      ? 0
      : _meta[id]!['buyerCount'] + _meta[id]!['sellerCount'];
  void _refresh() {
    if (_closed) return;
    for (final entry in _meta.entries) {
      final id = entry.key, d = entry.value, peer = _peer(d);
      final item = Conversation(
        id: id,
        listingId: d['listing'],
        participant: _profiles[peer] ?? _person(peer, {}),
        lastMessage: d['text'],
        lastMessageAt: (d['at'] as Timestamp).toDate(),
        unreadCount: (_incoming(id) - (_prefs[id]?['seen'] as int? ?? 0)).clamp(
          0,
          2147483647,
        ),
        isMuted: _prefs[id]?['muted'] == true,
        isBlocked: _blocked.contains(peer),
      );
      final index = rooms.indexWhere((c) => c.id == id);
      if (index < 0) {
        rooms.add(item);
      } else {
        rooms[index] = item;
      }
    }
    for (final peer in _blocked) {
      if (rooms.any((c) => c.participant.id == peer)) continue;
      if (!_profiles.containsKey(peer) && _loading.add(peer)) {
        unawaited(_profile(peer));
      }
    }
    for (var i = 0; i < rooms.length; i++) {
      final c = rooms[i];
      if (!_meta.containsKey(c.id)) {
        rooms[i] = c.copyWith(
          isBlocked: _blocked.contains(c.participant.id),
          isMuted: _prefs[c.id]?['muted'] == true,
        );
      }
    }
    notifyListeners();
  }

  @override
  bool visible(Conversation c) =>
      _ready &&
      _havePrefs &&
      _haveBlocks &&
      _version(c.id) > (_prefs[c.id]?['hidden'] ?? 0);
  @override
  List<Conversation> get blockedConversations => [
    for (final peer in _blocked)
      Conversation(
        id: 'block:$peer',
        listingId: '',
        participant: _profiles[peer] ?? _person(peer, {}),
        lastMessage: '',
        lastMessageAt: DateTime.fromMillisecondsSinceEpoch(0),
        isBlocked: true,
      ),
  ];
  @override
  Conversation? openOrCreateForListing(Listing listing) {
    final peer = listing.seller.id;
    if (peer == currentUserId) return null;
    final id = '${listing.id}_${currentUserId}_$peer';
    final existing = conversationById(id);
    if (existing != null) return existing;
    _profiles[peer] = listing.seller;
    final c = Conversation(
      id: id,
      listingId: listing.id,
      participant: listing.seller,
      lastMessage: '',
      lastMessageAt: DateTime.now(),
      isBlocked: _blocked.contains(peer),
    );
    rooms.add(c);
    return c;
  }

  @override
  void watch(String id) {
    _views[id] = (_views[id] ?? 0) + 1;
    if (_meta.containsKey(id) && !_listeners.containsKey(id)) _listen(id);
  }

  @override
  void leave(String id) {
    if ((_views[id] ?? 0) > 1) {
      _views[id] = _views[id]! - 1;
      return;
    }
    _views.remove(id);
    _listeners.remove(id)?.cancel();
    _outbox.removeWhere(
      (_, m) => m.conversationId == id && m.status == MessageStatus.sent,
    );
    _windows.remove(id);
    _history.remove(id);
    _hasMore.remove(id);
  }

  @override
  bool more(String id) => _hasMore.contains(id);
  @override
  void older(String id) {
    _windows[id] = (_windows[id] ?? pageSize) + pageSize;
    _listen(id);
  }

  void _listen(String id) {
    _listeners.remove(id)?.cancel();
    final limit = _windows[id] ?? pageSize;
    _listeners[id] = _chats
        .doc(id)
        .collection('messages')
        .orderBy('at', descending: true)
        .limit(limit + 1)
        .snapshots(includeMetadataChanges: true)
        .listen((snap) {
          if (_closed || snap.metadata.hasPendingWrites) return;
          if (snap.docs.length > limit) {
            _hasMore.add(id);
          } else {
            _hasMore.remove(id);
          }
          _history[id] = snap.docs
              .take(limit)
              .map((doc) {
                final d = doc.data();
                _outbox.remove(doc.id);
                return ChatMessage(
                  id: doc.id,
                  conversationId: id,
                  senderId: d['sender'],
                  text: d['text'],
                  sentAt: (d['at'] as Timestamp).toDate(),
                  status: MessageStatus.sent,
                );
              })
              .toList()
              .reversed
              .toList();
          notifyListeners();
        }, onError: _fail);
  }

  @override
  List<ChatMessage> messagesFor(String conversationId) => [
    ...?_history[conversationId],
    ..._outbox.values.where((m) => m.conversationId == conversationId),
  ];
  @override
  bool sendMessage(String conversationId, String text) {
    final id = conversationId;
    final c = conversationById(id);
    if (c == null ||
        c.isBlocked ||
        text.trim().isEmpty ||
        text.trim().length > 1500) {
      return false;
    }
    unawaited(
      _send(c, _chats.doc(id).collection('messages').doc().id, text.trim()),
    );
    return true;
  }

  @override
  void retry(ChatMessage message) {
    final m = message;
    final c = conversationById(m.conversationId);
    if (c != null &&
        !c.isBlocked &&
        _outbox[m.id]?.status == MessageStatus.failed) {
      unawaited(_send(c, m.id, m.text));
    }
  }

  Future<void> _send(Conversation c, String mid, String text) async {
    final ref = _chats.doc(c.id);
    final members =
        _meta[c.id]?['members'] ?? [currentUserId, c.participant.id];
    final now = DateTime.now();
    ChatMessage pending(MessageStatus status) => ChatMessage(
      id: mid,
      conversationId: c.id,
      senderId: currentUserId,
      text: text,
      sentAt: now,
      status: status,
    );
    _outbox[mid] = pending(MessageStatus.sending);
    notifyListeners();
    final message = {
      'sender': currentUserId,
      'text': text,
      'at': FieldValue.serverTimestamp(),
    };
    final batch = db.batch();
    batch.set(ref, {
      'members': members,
      'listing': c.listingId,
      'messageId': mid,
      ...message,
      'buyerCount': FieldValue.increment(members[0] == currentUserId ? 1 : 0),
      'sellerCount': FieldValue.increment(members[1] == currentUserId ? 1 : 0),
    }, SetOptions(merge: true));
    batch.set(ref.collection('messages').doc(mid), message);
    try {
      await batch.commit().timeout(const Duration(seconds: 18));
      if (_outbox.containsKey(mid)) {
        if (_views.containsKey(c.id)) {
          _outbox[mid] = pending(MessageStatus.sent);
        } else {
          _outbox.remove(mid);
        }
      }
    } catch (_) {
      if (_outbox.containsKey(mid)) {
        _outbox[mid] = pending(MessageStatus.failed);
      }
    }
    notifyListeners();
  }

  Future<bool> _write(Future<void> write) async {
    try {
      await write.timeout(const Duration(seconds: 12));
      return true;
    } catch (_) {
      _fail('write');
      return false;
    }
  }

  Future<bool> _pref(String id, _Data fields) => _write(
    _me.collection('chatPrefs').doc(id).set(fields, SetOptions(merge: true)),
  );
  final _reading = <String>{};
  @override
  void markRead(String conversationId) async {
    final id = conversationId;
    if ((conversationById(id)?.unreadCount ?? 0) == 0 || !_reading.add(id)) {
      return;
    }
    if (!(_history[id]?.any((m) => m.id == _meta[id]?['messageId']) ?? false)) {
      _reading.remove(id);
      return;
    }
    final count = _incoming(id);
    await _pref(id, {'seen': count});
    _reading.remove(id);
    if (!_closed && _views.containsKey(id) && _incoming(id) > count) {
      notifyListeners();
    }
  }

  @override
  Future<bool> hide(String id) =>
      _pref(id, {'hidden': _version(id), 'seen': _incoming(id)});
  @override
  Future<bool> mute(String id) =>
      _pref(id, {'muted': !(conversationById(id)?.isMuted ?? false)});
  @override
  Future<bool> block(String id) {
    if (id.startsWith('block:')) {
      return _write(_me.collection('blocks').doc(id.substring(6)).delete());
    }
    final c = conversationById(id)!;
    final ref = _me.collection('blocks').doc(c.participant.id);
    return _write(
      c.isBlocked
          ? ref.delete()
          : ref.set({'at': FieldValue.serverTimestamp()}),
    );
  }
}
