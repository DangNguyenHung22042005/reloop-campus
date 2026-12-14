part of 'conversation_screen.dart';

typedef _Post = bool Function(String text, {Fields extra, Uint8List? image});

Future<void> _attachments(
  BuildContext context,
  CloudMessagingStore api,
  Conversation c,
  _Post send,
) async {
  final option = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, icon, label) in [
              (0, Icons.photo_outlined, 'Ảnh từ thư viện'),
              (1, Icons.place_outlined, 'Gợi ý điểm gặp VKU'),
              (2, Icons.handshake_outlined, 'Chia sẻ đề nghị đã có'),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: () => Navigator.pop(ctx, i),
              ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted || option == null) return;
  if (option == 0) {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (picked == null) return;
      var data = await PhotoUploader.compress(picked.path, PhotoKind.listing);
      if (data.length > 307200) {
        data = await PhotoUploader.compress(picked.path, PhotoKind.avatar);
      }
      if (data.length > 307200) {
        throw const PhotoUploadException(
          'Ảnh vẫn quá lớn sau khi nén. Hãy chọn ảnh khác.',
        );
      }
      if (!context.mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: const Text('Gửi ảnh riêng?'),
          content: Column(
            children: [
              Image.memory(data, height: 200),
              const SizedBox(height: 8),
              Text(
                '${(data.length / 1024).ceil()} KB · Chỉ gửi cho người trong cuộc trò chuyện. Người nhận có thể lưu lại ảnh.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Gửi ảnh'),
            ),
          ],
        ),
      );
      if (context.mounted && ok == true) {
        send('Ảnh riêng', extra: {'photo': true}, image: data);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is PhotoUploadException
                  ? e.message
                  : 'Chưa đọc được ảnh. Vui lòng thử lại.',
            ),
          ),
        );
      }
    }
    return;
  }
  if (option == 1) {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .8,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text('Gợi ý điểm gặp', style: Theme.of(ctx).textTheme.titleLarge),
              const Text(
                'Chọn một điểm để gửi. Thao tác này không đổi lịch đã chốt.',
              ),
              CampusPicker(
                value: '',
                onChanged: (value) => Navigator.pop(ctx, value),
              ),
            ],
          ),
        ),
      ),
    );
    final point = CampusPoint.named(selected);
    if (context.mounted && point != null) {
      send(point.label, extra: {'campus': point.data});
    }
    return;
  }
  final repo = DealRepository(api.currentUserId, firestore: api.db);
  final selected = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: StreamBuilder(
        stream: repo.inbox(),
        builder: (_, s) {
          if (s.hasError) return const Text('Chưa tải được giao dịch.');
          if (!s.hasData) return const LinearProgressIndicator();
          final deals = s.data!.where((d) => d.listingMatch(c));
          return ListView(
            shrinkWrap: true,
            children: [
              const ListTile(title: Text('Chọn giao dịch để gửi')),
              if (deals.isEmpty)
                const ListTile(
                  title: Text(
                    'Chưa có giao dịch chung. Hãy gửi đề nghị từ tin đăng.',
                  ),
                ),
              for (final d in deals)
                ListTile(
                  title: Text(d.title),
                  subtitle: Text(
                    '${d.terms} · ${d.state.label}\n${dateLabel(d.date("at")!)}',
                  ),
                  onTap: () => Navigator.pop(ctx, d.id),
                ),
            ],
          );
        },
      ),
    ),
  );
  if (context.mounted && selected != null) {
    send('Đề nghị giao dịch', extra: {'deal': selected});
  }
}

extension on Deal {
  bool listingMatch(Conversation c) =>
      data['listing'] == c.listingId &&
      (seller == c.participant.id || buyer == c.participant.id);
}

class _Quote extends StatefulWidget {
  const _Quote({super.key, required this.ref});
  final DocumentReference<Fields> ref;
  @override
  State<_Quote> createState() => _QuoteState();
}

class _QuoteState extends State<_Quote> {
  late final updates = widget.ref.snapshots();
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: updates,
    builder: (_, s) {
      final text =
          s.data?.data()?['text'] ??
          (s.hasError ? 'Không tải được tin gốc' : 'Đang tải tin gốc…');
      return Container(
        padding: const EdgeInsets.all(8),
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: context.panel(AppColors.mint),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '↪ $text',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: context.palette.onSurface, fontSize: 12),
        ),
      );
    },
  );
}

class _PrivatePhoto extends StatefulWidget {
  const _PrivatePhoto(this.ref, {super.key});
  final DocumentReference<Fields> ref;
  @override
  State<_PrivatePhoto> createState() => _PrivatePhotoState();
}

class _PrivatePhotoState extends State<_PrivatePhoto> {
  late var updates = widget.ref.snapshots(includeMetadataChanges: true);
  bool zoom = false;
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: updates,
    builder: (_, s) {
      final value = s.data?.data()?['bytes'];
      if (s.hasError ||
          s.data?.metadata.isFromCache == true ||
          s.hasData && value is! Blob) {
        return TextButton(
          style: TextButton.styleFrom(
            backgroundColor: AppColors.paper,
            foregroundColor: AppColors.forest,
          ),
          onPressed: () => setState(
            () => updates = widget.ref.snapshots(includeMetadataChanges: true),
          ),
          child: const Text('Ảnh không khả dụng · Thử lại'),
        );
      }
      if (value is! Blob) return const LinearProgressIndicator();
      return GestureDetector(
        onTap: () => setState(() => zoom = !zoom),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            value.bytes,
            width: 240,
            height: zoom ? null : 160,
            fit: zoom ? BoxFit.contain : BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
          ),
        ),
      );
    },
  );
}

class _DealCard extends StatefulWidget {
  const _DealCard(this.repo, this.id, {super.key});
  final DealRepository repo;
  final String id;
  @override
  State<_DealCard> createState() => _DealCardState();
}

class _DealCardState extends State<_DealCard> {
  late final updates = widget.repo.watch(widget.id);
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: updates,
    builder: (_, s) {
      if (s.hasError) return const Icon(Icons.error_outline);
      if (!s.hasData) return const LinearProgressIndicator();
      final d = s.data!, place = d.data['place'] as String;
      final p = CampusPoint.decode(d.data['campusPoint'], place);
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                d.title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(d.terms),
              Text(d.state.label),
              if (d.date('meeting') case final DateTime at)
                Text('$place · ${dateLabel(at)}'),
              if (p != null) DirectionsButton(p),
              TextButton(
                onPressed: () => openDeal(context, widget.repo, widget.id),
                child: const Text('Mở giao dịch →'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _RichMessage extends StatelessWidget {
  const _RichMessage({
    super.key,
    required this.api,
    required this.message,
    required this.blocked,
    required this.respond,
    this.seen,
  });
  final CloudMessagingStore api;
  final ChatMessage message;
  final bool blocked;
  final ValueChanged<String> respond;
  final DateTime? seen;
  bool get mine => message.senderId == api.currentUserId;

  Future<void> actions(BuildContext context) async {
    final m = message;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!blocked) ...[
                Wrap(
                  children: [
                    for (final emoji in ChatMessage.reactions)
                      IconButton(
                        isSelected: api.ownReaction(m) == emoji,
                        style: IconButton.styleFrom(
                          backgroundColor: api.ownReaction(m) == emoji
                              ? AppColors.mint
                              : null,
                        ),
                        onPressed: () => Navigator.pop(c, emoji),
                        icon: Text(emoji, style: const TextStyle(fontSize: 21)),
                      ),
                  ],
                ),
                ListTile(
                  leading: const Icon(Icons.reply),
                  title: const Text('Trả lời'),
                  onTap: () => Navigator.pop(c, 'reply'),
                ),
                ListTile(
                  leading: const Icon(Icons.push_pin_outlined),
                  title: Text(m.pinned ? 'Bỏ ghim' : 'Ghim cho cả hai'),
                  onTap: () => Navigator.pop(c, 'pin'),
                ),
              ],
              if (mine)
                ListTile(
                  leading: const Icon(Icons.undo),
                  title: const Text('Thu hồi với cả hai'),
                  onTap: () => Navigator.pop(c, 'recall'),
                ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == 'reply') {
      respond(m.id);
      return;
    }
    try {
      if (choice == 'pin') {
        await api.change(m, pinned: !m.pinned);
      } else if (choice == 'recall') {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Thu hồi tin nhắn?'),
            content: const Text(
              'Nội dung sẽ bị gỡ ở cả hai phía. Không thể xóa bản sao người nhận đã lưu.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Thu hồi'),
              ),
            ],
          ),
        );
        if (ok == true) await api.recall(m);
      } else {
        await api.change(
          m,
          reaction: api.ownReaction(m) == choice ? '' : choice,
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Chưa cập nhật được tin. Kiểm tra kết nối, quyền và trạng thái tin.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = message, id = m.conversationId;
    final delivered = m.status == MessageStatus.sent;
    final point = CampusPoint.decode(m.extra['campus'], m.text);
    final emojis = [
      m.extra['buyerReact'],
      m.extra['sellerReact'],
    ].whereType<String>().where((e) => e.isNotEmpty).join(' ');
    return GestureDetector(
      onLongPress: delivered && !m.recalled && (!blocked || mine)
          ? () => actions(context)
          : null,
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (m.pinned) const Text('📌 Đã ghim'),
          _MessageBubble(
            message: m,
            isMine: mine,
            seen: !blocked && seen != null && !m.sentAt.isAfter(seen!),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (m.reply != null)
                  _Quote(
                    key: ValueKey(m.reply),
                    ref: api.message(id, m.reply!),
                  ),
                if (m.photo && delivered && !blocked)
                  _PrivatePhoto(
                    api.room(id).collection('photos').doc(m.id),
                    key: ValueKey(m.id),
                  ),
                if (point != null) Card(child: DirectionsButton(point)),
                if (m.extra['deal'] case final String key)
                  _DealCard(
                    DealRepository(api.currentUserId, firestore: api.db),
                    key,
                    key: ValueKey(key),
                  ),
              ],
            ),
          ),
          if (emojis.isNotEmpty)
            Text(emojis, style: const TextStyle(fontSize: 18)),
        ],
      ),
    );
  }
}

bool chatTextMatches(String text, String query) {
  final key = normalizeSearch(query);
  return key.isEmpty
      ? text.contains(query.trim())
      : normalizeSearch(text).contains(key);
}

class _SearchChat extends StatefulWidget {
  const _SearchChat(this.api, this.room, this.pins, this.respond);
  final CloudMessagingStore api;
  final Conversation room;
  final bool pins;
  final ValueChanged<String> respond;
  @override
  State<_SearchChat> createState() => _SearchChatState();
}

class _SearchChatState extends State<_SearchChat> {
  late bool pins = widget.pins;
  String query = '';
  Stream<QuerySnapshot<Fields>> stream() {
    final messages = widget.api.room(widget.room.id).collection('messages');
    return (pins
            ? messages.where('pinned', isEqualTo: true)
            : messages.orderBy('at', descending: true))
        .snapshots(includeMetadataChanges: true)
        .where((s) => !s.metadata.hasPendingWrites);
  }

  late var results = stream();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(pins ? 'Tin đã ghim' : 'Tìm trong chat'),
      actions: [
        IconButton(
          tooltip: pins ? 'Tất cả tin' : 'Tin đã ghim',
          onPressed: () => setState(() {
            pins = !pins;
            results = stream();
          }),
          icon: Icon(pins ? Icons.push_pin : Icons.push_pin_outlined),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Nhập từ khóa…',
              ),
            ),
          ),
          Expanded(
            child: !pins && query.trim().isEmpty
                ? const Center(
                    child: Text('Tìm cả tin cũ, có dấu hoặc không dấu.'),
                  )
                : StreamBuilder(
                    stream: results,
                    builder: (ctx, s) {
                      if (s.hasError) {
                        return Center(
                          child: TextButton(
                            onPressed: () => setState(() => results = stream()),
                            child: const Text('Thử tìm lại'),
                          ),
                        );
                      }
                      if (!s.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final docs =
                          s.data!.docs
                              .where(
                                (d) =>
                                    d.data()['recalled'] != true &&
                                    chatTextMatches(d['text'], query),
                              )
                              .toList()
                            ..sort(
                              (a, b) =>
                                  (b['at'] as Timestamp).compareTo(a['at']),
                            );
                      if (docs.isEmpty) {
                        return const Center(
                          child: Text('Không có tin phù hợp.'),
                        );
                      }
                      return ListView.builder(
                        itemCount: docs.length,
                        itemBuilder: (_, i) {
                          final doc = docs[i],
                              data = doc.data(),
                              time = (data['at'] as Timestamp).toDate();
                          final m = ChatMessage(
                            id: doc.id,
                            conversationId: widget.room.id,
                            senderId: data['sender'],
                            text: data['text'],
                            sentAt: time,
                            status: MessageStatus.sent,
                            extra: data,
                          );
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Text(dateLabel(time)),
                                _RichMessage(
                                  key: ValueKey(m.id),
                                  api: widget.api,
                                  message: m,
                                  blocked: widget.room.isBlocked,
                                  respond: (key) {
                                    Navigator.pop(context);
                                    widget.respond(key);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}
