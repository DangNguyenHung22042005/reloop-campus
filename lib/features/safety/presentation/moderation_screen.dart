import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/report_models.dart';

class ModeratorEntry extends StatefulWidget {
  const ModeratorEntry({super.key, required this.uid});
  final String uid;
  @override
  State<ModeratorEntry> createState() => _ModeratorEntryState();
}

class _ModeratorEntryState extends State<ModeratorEntry> {
  late final role = FirebaseFirestore.instance
      .collection('moderators')
      .doc(widget.uid)
      .snapshots(includeMetadataChanges: true);
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: role,
    builder: (context, snapshot) {
      if (snapshot.hasError ||
          snapshot.data?.metadata.isFromCache != false ||
          snapshot.data?.exists != true) {
        return const SizedBox.shrink();
      }
      return ListTile(
        leading: const Icon(Icons.shield_outlined),
        title: const Text('Kiểm duyệt báo cáo'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => _Review(uid: widget.uid)),
        ),
      );
    },
  );
}

class _Review extends StatefulWidget {
  const _Review({required this.uid});
  final String uid;
  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  static const statuses = {
    'pending': 'Chờ xử lý',
    'reviewing': 'Đang xem',
    'resolved': 'Đã xử lý',
    'dismissed': 'Bác bỏ',
  };
  static const types = {
    'listing': 'Tin đăng',
    'user': 'Tài khoản',
    'conversation': 'Hội thoại',
    'deal': 'Sự cố giao dịch',
    'support': 'Hỗ trợ',
  };
  final reports = FirebaseFirestore.instance
      .collection('reports')
      .orderBy('createdAt', descending: true)
      .snapshots(includeMetadataChanges: true);
  String filter = 'pending', type = 'all';
  Future<void> decide(DocumentSnapshot doc, String status) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Chuyển sang “${statuses[status]}”?'),
        content: const Text(
          'Chỉ cập nhật hồ sơ báo cáo. Không tự xóa tin hoặc khóa tài khoản.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    try {
      await doc.reference
          .update({
            'status': status,
            'reviewedBy': widget.uid,
            'reviewedAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không thể cập nhật. Kiểm tra lại trạng thái và quyền.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kiểm duyệt báo cáo')),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: filter,
                    items: [
                      for (final e in statuses.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => setState(() => filter = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: type,
                    items: [
                      for (final e in {'all': 'Tất cả', ...types}.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => setState(() => type = v!),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder(
              stream: reports,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Không thể truy cập báo cáo.'),
                  );
                }
                if (!snapshot.hasData || snapshot.data!.metadata.isFromCache) {
                  return const Center(child: CircularProgressIndicator());
                }
                final rows = snapshot.data!.docs
                    .where(
                      (d) =>
                          d['status'] == filter &&
                          (type == 'all' || d['targetType'] == type),
                    )
                    .toList();
                if (rows.isEmpty) {
                  return const Center(child: Text('Không có báo cáo phù hợp.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final d = rows[i];
                    return Card(
                      key: ValueKey(d.id),
                      child: ExpansionTile(
                        title: Text(
                          ReportReason.values.byName(d['reason']).label,
                        ),
                        subtitle: Text(
                          '${types[d['targetType']]} · ${statuses[filter]}',
                        ),
                        childrenPadding: const EdgeInsets.all(16),
                        children: [
                          SelectableText(
                            'Đối tượng · ${d['targetId']}\nNgười gửi · ${d['reporterId']}\n\n${d['details']}',
                          ),
                          if (filter == 'pending' || filter == 'reviewing')
                            Wrap(
                              children: [
                                for (final key in [
                                  'reviewing',
                                  'resolved',
                                  'dismissed',
                                ])
                                  if (key != filter)
                                    TextButton(
                                      onPressed: () => decide(d, key),
                                      child: Text(statuses[key]!),
                                    ),
                              ],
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
