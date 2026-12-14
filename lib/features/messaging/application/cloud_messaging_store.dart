import 'dart:typed_data';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

import '../../marketplace/domain/marketplace_models.dart';
import '../domain/messaging_models.dart';
import 'messaging_store.dart';

typedef ChatFields = Map<String, dynamic>;

class CloudMessagingStore extends MessagingStore {
  CloudMessagingStore(super.currentUserId, {FirebaseFirestore? firestore})
    : db = firestore ?? FirebaseFirestore.instance,
      super.empty() {
    reconnect();
  }
  final FirebaseFirestore db;
  CollectionReference<ChatFields> get _chats => db.collection('chats');
  DocumentReference<ChatFields> get _me =>
      db.collection('users').doc(currentUserId);
  final _subscriptions = <StreamSubscription>[];
  final _profiles = <String, Seller>{};
  final _watchedPeers = <String>{};
  final _blocked = <String>{};
  final _prefs = <String, ChatFields>{};
  final _meta = <String, ChatFields>{};
  final _history = <String, List<ChatMessage>>{};
  final _outbox = <String, ChatMessage>{};
  final _pendingImages = <String, Uint8List>{};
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
    _watchedPeers.clear();
    void listen(
      Query<ChatFields> query,
      void Function(List<QueryDocumentSnapshot<ChatFields>>) update,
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
        if (_watchedPeers.add(peer)) {
          _watchProfile(peer);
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

  String _peer(ChatFields data) =>
      (data['members'] as List).firstWhere((v) => v != currentUserId) as String;
  void _watchProfile(String peer) {
    _subscriptions.add(
      db
          .collection('publicProfiles')
          .doc(peer)
          .snapshots()
          .listen(
            (doc) {
              if (_closed) return;
              _profiles[peer] = _person(peer, doc.data() ?? {});
              _refresh();
            },
            onError: (_) {
              _profiles.remove(peer);
              _refresh();
            },
          ),
    );
  }

  Seller _person(String peer, ChatFields data) {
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
      if (_watchedPeers.add(peer)) {
        _watchProfile(peer);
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
    _profiles.putIfAbsent(peer, () => listing.seller);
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
                _pendingImages.remove(doc.id);
                _outbox.remove(doc.id);
                return ChatMessage(
                  id: doc.id,
                  conversationId: id,
                  extra: d,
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
  bool sendMessage(
    String conversationId,
    String text, {
    ChatFields extra = const {},
    Uint8List? image,
  }) {
    final id = conversationId;
    final c = conversationById(id);
    if (c == null ||
        c.isBlocked ||
        text.trim().isEmpty ||
        text.trim().length > 1500) {
      return false;
    }
    final mid = _chats.doc(id).collection('messages').doc().id;
    if (image != null) _pendingImages[mid] = image;
    unawaited(_send(c, mid, text.trim(), extra));
    return true;
  }

  @override
  void retry(ChatMessage message) {
    final m = message;
    final c = conversationById(m.conversationId);
    if (c != null &&
        !c.isBlocked &&
        _outbox[m.id]?.status == MessageStatus.failed) {
      unawaited(_send(c, m.id, m.text, m.extra));
    }
  }

  Future<void> _send(
    Conversation c,
    String mid,
    String text,
    ChatFields extra,
  ) async {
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
      extra: extra,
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
    batch.set(ref.collection('messages').doc(mid), {...message, ...extra});
    final bytes = _pendingImages[mid];
    if (bytes != null) {
      batch.set(ref.collection('photos').doc(mid), {'bytes': Blob(bytes)});
    }
    try {
      await batch.commit().timeout(const Duration(seconds: 18));
      _pendingImages.remove(mid);
      if (_outbox.containsKey(mid)) {
        if (_views.containsKey(c.id)) {
          _outbox[mid] = pending(MessageStatus.sent);
        } else {
          _outbox.remove(mid);
        }
      }
    } catch (error) {
      // The first batch may have reached the server before a retry was rejected.
      if (error is FirebaseException && _outbox.containsKey(mid)) {
        try {
          final existing = await ref
              .collection('messages')
              .doc(mid)
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 4));
          if (existing.data()?['sender'] == currentUserId) {
            _pendingImages.remove(mid);
            _outbox.remove(mid);
          }
        } catch (_) {
          /* Keep the same ID and bytes for retry. */
        }
      }
      if (_outbox.containsKey(mid)) {
        _outbox[mid] = pending(MessageStatus.failed);
      }
    }
    notifyListeners();
  }

  DocumentReference<ChatFields> room(String id) => _chats.doc(id);
  DocumentReference<ChatFields> message(String id, String key) =>
      room(id).collection('messages').doc(key);
  Future<void> signal(String id, ChatFields fields) async {
    if (!publishedRoom(id) || conversationById(id)?.isBlocked != false) return;
    try {
      await room(id)
          .collection('presence')
          .doc(currentUserId)
          .set(fields, SetOptions(merge: true))
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      /* Optional indicators must not break messaging when blocked. */
    }
  }

  Future<void> change(ChatMessage m, {String? reaction, bool? pinned}) async {
    final buyer = _meta[m.conversationId]!['members'][0] == currentUserId;
    await message(m.conversationId, m.id)
        .update({
          'pinned': ?pinned,
          (buyer ? 'buyerReact' : 'sellerReact'): ?reaction,
        })
        .timeout(const Duration(seconds: 12));
  }

  String? ownReaction(ChatMessage m) =>
      m.extra[_meta[m.conversationId]?['members'][0] == currentUserId
          ? 'buyerReact'
          : 'sellerReact'];
  Future<void> recall(ChatMessage m) async {
    final parent = room(m.conversationId),
        ref = message(m.conversationId, m.id);
    await db.runTransaction<void>((tx) async {
      final head = (await tx.get(parent)).data()!;
      final old = (await tx.get(ref)).data()!;
      if (old['recalled'] == true) return;
      const tomb = 'Tin nhắn đã thu hồi';
      tx.set(ref, {
        'sender': currentUserId,
        'at': old['at'],
        'text': tomb,
        'recalled': true,
      });
      if (head['messageId'] == m.id) tx.update(parent, {'text': tomb});
      if (old['photo'] == true) {
        tx.delete(parent.collection('photos').doc(m.id));
      }
    });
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

  Future<bool> _pref(String id, ChatFields fields) => _write(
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
    final stamp = _meta[id]?['at'];
    await _pref(id, {'seen': count});
    if (stamp != null) unawaited(signal(id, {'seen': stamp}));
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
