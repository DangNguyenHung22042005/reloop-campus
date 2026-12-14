import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/report_models.dart';
import '../../marketplace/domain/listing_search.dart';

typedef Data = Map<String, dynamic>;
const sections = {
  'stats': 'Tổng quan',
  'reports': 'Báo cáo',
  'listings': 'Tin đăng',
  'accounts': 'Tài khoản',
  'audit': 'Nhật ký',
};
const icons = {
  'stats': Icons.insights,
  'reports': Icons.flag_outlined,
  'listings': Icons.inventory_2_outlined,
  'accounts': Icons.people_outline,
  'audit': Icons.history,
};
const labels = {
  'hide': 'Ẩn tin',
  'restore': 'Khôi phục tin',
  'lock': 'Khóa tài khoản',
  'unlock': 'Mở khóa',
  'reviewing': 'Đang xem',
  'dismissed': 'Bác bỏ',
  'resolved': 'Đã xử lý',
  'pending': 'Chờ xử lý',
};
const types = {
  'listing': 'Tin đăng',
  'user': 'Tài khoản',
  'conversation': 'Hội thoại',
  'deal': 'Sự cố giao dịch',
  'support': 'Hỗ trợ',
};
FirebaseFirestore get db => FirebaseFirestore.instance;
Stream<DocumentSnapshot<Data>> role(String uid) => db
    .collection('moderators')
    .doc(uid)
    .snapshots(includeMetadataChanges: true);
List<String> rights(Data? data) =>
    sections.keys.where((k) => data?[k] == true).toList();
String stamp(dynamic value) {
  if (value is! Timestamp) return '—';
  final d = value.toDate().toUtc().add(const Duration(hours: 7));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} · ${two(d.hour)}:${two(d.minute)}';
}

class ModeratorEntry extends StatefulWidget {
  const ModeratorEntry({super.key, required this.uid});
  final String uid;
  @override
  State<ModeratorEntry> createState() => _EntryState();
}

class _EntryState extends State<ModeratorEntry> {
  late final stream = role(widget.uid);
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: stream,
    builder: (context, s) {
      if (s.hasError ||
          s.data?.metadata.isFromCache != false ||
          rights(s.data?.data()).isEmpty) {
        return const SizedBox.shrink();
      }
      return ListTile(
        leading: const Icon(Icons.shield_outlined),
        title: const Text('Quản trị ReLoop'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => AdminDashboard(uid: widget.uid),
          ),
        ),
      );
    },
  );
}

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key, required this.uid, this.logout});
  final String uid;
  final VoidCallback? logout;
  @override
  State<AdminDashboard> createState() => _DashboardState();
}

class _DashboardState extends State<AdminDashboard> {
  late var stream = role(widget.uid);
  String? tab;
  int revision = 0;
  void reload() => setState(() {
    stream = role(widget.uid);
    revision++;
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Quản trị ReLoop'),
      actions: [
        IconButton(
          onPressed: reload,
          tooltip: 'Tải lại',
          icon: const Icon(Icons.refresh),
        ),
        if (widget.logout != null)
          IconButton(
            onPressed: widget.logout,
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout),
          ),
      ],
    ),
    body: SafeArea(
      child: StreamBuilder(
        stream: stream,
        builder: (context, s) {
          if (s.hasError || s.data?.metadata.isFromCache == true) {
            return _Retry(reload);
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = s.requireData.data();
          final allowed = rights(data);
          if (allowed.isEmpty) {
            return const Center(
              child: Text('Tài khoản chưa được cấp quyền quản trị.'),
            );
          }
          final active = allowed.contains(tab) ? tab! : allowed.first;
          return AdminLayout(
            allowed: allowed,
            active: active,
            select: (key) => setState(() => tab = key),
            body: _Panel(
              key: ValueKey('$active/$revision'),
              uid: widget.uid,
              section: active,
              review: data?['review'] == true,
              reload: reload,
            ),
          );
        },
      ),
    ),
  );
}

class AdminLayout extends StatelessWidget {
  const AdminLayout({
    super.key,
    required this.allowed,
    required this.active,
    required this.select,
    required this.body,
  });
  final List<String> allowed;
  final String active;
  final ValueChanged<String> select;
  final Widget body;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide = c.maxWidth >= 760;
      final nav = SingleChildScrollView(
        scrollDirection: wide ? Axis.vertical : Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: Flex(
          direction: wide ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final k in allowed)
              Padding(
                padding: const EdgeInsets.all(4),
                child: ChoiceChip(
                  showCheckmark: false,
                  avatar: Icon(icons[k], size: 18),
                  label: Text(sections[k]!),
                  selected: k == active,
                  onSelected: (_) => select(k),
                ),
              ),
          ],
        ),
      );
      final content = Expanded(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: body,
          ),
        ),
      );
      return wide
          ? Row(children: [nav, const VerticalDivider(), content])
          : Column(children: [nav, content]);
    },
  );
}

class _Retry extends StatelessWidget {
  const _Retry(this.reload);
  final VoidCallback reload;
  @override
  Widget build(BuildContext context) => Center(
    child: TextButton.icon(
      onPressed: reload,
      icon: const Icon(Icons.refresh),
      label: const Text('Kiểm tra kết nối và quyền · Thử lại'),
    ),
  );
}

class _Panel extends StatefulWidget {
  const _Panel({
    super.key,
    required this.uid,
    required this.section,
    required this.review,
    required this.reload,
  });
  final String uid, section;
  final bool review;
  final VoidCallback reload;
  @override
  State<_Panel> createState() => _PanelState();
}

const listingStates = {
  'active': 'Công khai',
  'hidden': 'Chủ tin đã ẩn',
  'moderated': 'Quản trị đã ẩn',
  'held': 'Đang giữ món',
  'sold': 'Đã trao đổi',
};
const listingModes = {
  'sell': 'Bán',
  'giveAway': 'Tặng',
  'swap': 'Đổi',
  'borrow': 'Mượn',
};

String adminStatus(String section, Data data, bool locked) => switch (section) {
  'accounts' => locked ? 'locked' : 'active',
  'audit' => data['action'] ?? '',
  'listings' when data['hold'] != null && data['status'] == 'hidden' => 'held',
  _ => data['status'] ?? '',
};

class AdminFilters {
  String status = 'all', type = 'all', mode = 'all', search = '';
  bool get applied =>
      status != 'all' || type != 'all' || mode != 'all' || search.isNotEmpty;
  bool matches(
    String section,
    String id,
    Data data,
    bool locked, {
    bool ignoreStatus = false,
  }) {
    if (data['status'] == 'deleted') return false;
    if (!ignoreStatus &&
        status != 'all' &&
        adminStatus(section, data, locked) != status) {
      return false;
    }
    final group = switch (section) {
      'reports' => data['targetType'],
      'listings' => data['category'],
      _ => data['kind'],
    };
    if (type != 'all' && group != type) return false;
    if (mode != 'all' &&
        !(data['exchangeModes'] as List? ?? []).contains(mode)) {
      return false;
    }
    if (search.isEmpty) return true;
    final text = [id, ...data.values].join(' ').toLowerCase();
    final folded = normalizeSearch(search);
    return text.contains(search.toLowerCase()) ||
        folded.isNotEmpty && normalizeSearch(text).contains(folded);
  }
}

class AdminFilterBar extends StatelessWidget {
  const AdminFilterBar({
    super.key,
    required this.section,
    required this.filters,
    required this.counts,
    required this.controller,
    required this.changed,
  });
  final String section;
  final AdminFilters filters;
  final Map<String, int> counts;
  final TextEditingController controller;
  final VoidCallback changed;
  @override
  Widget build(BuildContext context) {
    final states = switch (section) {
      'listings' => listingStates,
      'accounts' => const {'active': 'Hoạt động', 'locked': 'Đã khóa'},
      'reports' => {
        for (final k in ['pending', 'reviewing', 'resolved', 'dismissed'])
          k: labels[k]!,
      },
      _ => {
        for (final k in labels.keys)
          if (k != 'pending') k: labels[k]!,
      },
    };
    final groups = switch (section) {
      'listings' => {for (final c in campusCategories.skip(1)) c: c},
      'reports' => types,
      'audit' => {
        for (final k in ['reports', 'listings', 'accounts']) k: sections[k]!,
      },
      _ => const <String, String>{},
    };
    Widget dropdown(
      String hint,
      String value,
      Map<String, String> options,
      ValueChanged<String> select,
    ) => DropdownButton<String>(
      isExpanded: true,
      value: value,
      items: [
        for (final e in {'all': hint, ...options}.entries)
          DropdownMenuItem(
            value: e.key,
            child: Text(e.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) {
        select(v!);
        changed();
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Tìm theo tên, mã hoặc nội dung',
          ),
          onChanged: (v) {
            filters.search = v.trim();
            changed();
          },
        ),
        const SizedBox(height: 8),
        if (section == 'audit')
          dropdown(
            'Mọi thao tác',
            filters.status,
            states,
            (v) => filters.status = v,
          )
        else
          Wrap(
            spacing: 6,
            children: [
              for (final e in {'all': 'Tất cả', ...states}.entries)
                ChoiceChip(
                  label: Text('${e.value} (${counts[e.key] ?? 0})'),
                  showCheckmark: false,
                  selected: filters.status == e.key,
                  onSelected: (on) {
                    filters.status = on ? e.key : 'all';
                    changed();
                  },
                ),
            ],
          ),
        if (groups.isNotEmpty)
          LayoutBuilder(
            builder: (context, c) {
              final width = c.maxWidth >= 440
                  ? (c.maxWidth - 16) / 2
                  : c.maxWidth;
              return Wrap(
                spacing: 16,
                children: [
                  SizedBox(
                    width: width,
                    child: dropdown(
                      section == 'listings' ? 'Mọi danh mục' : 'Mọi đối tượng',
                      filters.type,
                      groups,
                      (v) => filters.type = v,
                    ),
                  ),
                  if (section == 'listings')
                    SizedBox(
                      width: width,
                      child: dropdown(
                        'Mọi hình thức',
                        filters.mode,
                        listingModes,
                        (v) => filters.mode = v,
                      ),
                    ),
                ],
              );
            },
          ),
        if (filters.applied)
          TextButton.icon(
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text('Xóa bộ lọc'),
            onPressed: () {
              controller.clear();
              filters
                ..status = 'all'
                ..mode = 'all'
                ..type = 'all'
                ..search = '';
              changed();
            },
          ),
      ],
    );
  }
}

class _PanelState extends State<_Panel> {
  final filters = AdminFilters();
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  bool busy = false;
  String get section => widget.section;
  late final summary = db
      .doc('adminStats/overview')
      .snapshots(includeMetadataChanges: true);
  late final rows = (switch (section) {
    'accounts' => db.collection('publicProfiles'),
    'listings' => db.collectionGroup('ownedListings'),
    'reports' =>
      db.collection('reports').orderBy('createdAt', descending: true),
    _ => db.collection('adminLog').orderBy('at', descending: true),
  }).snapshots(includeMetadataChanges: true);
  late final locks = db
      .collection('suspensions')
      .snapshots(includeMetadataChanges: true);
  Future<void> decide(QueryDocumentSnapshot<Data> doc, String action) async {
    if (busy) return;
    final target = section == 'listings' ? doc.reference.path : doc.id;
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        String input = '';
        return StatefulBuilder(
          builder: (context, update) => AlertDialog(
            scrollable: true,
            title: Text(labels[action]!),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(target),
                const SizedBox(height: 14),
                TextField(
                  maxLength: 300,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Lý do bắt buộc',
                  ),
                  onChanged: (v) => update(() => input = v.trim()),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: input.isEmpty
                    ? null
                    : () => Navigator.pop(context, input),
                child: const Text('Xác nhận'),
              ),
            ],
          ),
        );
      },
    );
    if (reason == null || !mounted) return;
    setState(() => busy = true);
    try {
      final log = db.collection('adminLog').doc();
      final ref = section == 'accounts'
          ? db.collection('suspensions').doc(target)
          : doc.reference;
      await db.runTransaction((tx) async {
        final current = (await tx.get(ref)).data();
        if (section == 'accounts'
            ? (current?['locked'] == true) == (action == 'lock')
            : current?['status'] != doc.data()['status']) {
          throw StateError('stale');
        }
        final at = FieldValue.serverTimestamp();
        final change = <String, dynamic>{'adminEvent': log.id};
        if (section == 'accounts') {
          tx.set(ref, {...change, 'locked': action == 'lock'});
        } else if (section == 'listings') {
          tx.update(ref, {
            ...change,
            'published': action == 'restore',
            'status': action == 'restore' ? 'active' : 'moderated',
            'updatedAt': at,
          });
        } else {
          tx.update(ref, {
            ...change,
            'status': action,
            'reviewedBy': widget.uid,
            'reviewedAt': at,
          });
        }
        tx.set(log, {
          'kind': section,
          'action': action,
          'reason': reason,
          'actor': widget.uid,
          'target': target,
          'at': at,
        });
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã ghi nhật ký · ${labels[action]}')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Chưa cập nhật được. Kiểm tra quyền, kết nối và trạng thái hiện tại.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget button(QueryDocumentSnapshot<Data> d, String action) => TextButton(
    onPressed: busy ? null : () => decide(d, action),
    child: Text(labels[action]!),
  );
  Widget row(QueryDocumentSnapshot<Data> doc, Set<String> locked) {
    final d = doc.data();
    final id = doc.id;
    final state = d['status'];
    final isLocked = locked.contains(id);
    final title = switch (section) {
      'accounts' => d['displayName'] ?? 'Thành viên',
      'reports' =>
        ReportReason.values
                .where((r) => r.name == d['reason'])
                .firstOrNull
                ?.label ??
            'Báo cáo',
      'listings' => d['title'] ?? 'Tin đăng',
      _ => labels[d['action']] ?? 'Thao tác',
    };
    final info = switch (section) {
      'accounts' => '${isLocked ? 'Đã khóa' : 'Hoạt động'} · $id',
      'reports' =>
        '${types[d['targetType']] ?? 'Khác'} · ${labels[state]}\n${stamp(d['createdAt'])}',
      'listings' =>
        '${d['category']} · ${listingStates[adminStatus(section, d, false)] ?? state}',
      _ => '${sections[d['kind']]} · ${stamp(d['at'])}',
    };
    return Card(
      key: ValueKey(id),
      child: ExpansionTile(
        title: Text(title),
        subtitle: Text(info),
        childrenPadding: const EdgeInsets.all(16),
        expandedAlignment: Alignment.centerLeft,
        children: [
          SelectableText(switch (section) {
            'reports' =>
              'Đối tượng · ${d['targetId']}\nNgười gửi · ${d['reporterId']}\n${d['details']}',
            'listings' =>
              'Mã tin · $id\nChủ tin · ${d['ownerId']}\n${d['description']}',
            'accounts' => d['university'] ?? '',
            _ =>
              'Người xử lý · ${d['actor']}\nĐối tượng · ${d['target']}\nLý do · ${d['reason']}',
          }),
          if (section == 'listings' &&
              d['coverUrl'] is String &&
              Uri.tryParse(d['coverUrl'])?.host == 'res.cloudinary.com')
            Image.network(
              d['coverUrl'],
              height: 150,
              errorBuilder: (_, _, _) => const Text('Không tải được ảnh'),
            ),
          Wrap(
            children: [
              if (section == 'reports' &&
                  widget.review &&
                  ['pending', 'reviewing'].contains(state))
                for (final action in ['reviewing', 'resolved', 'dismissed'])
                  if (action != state) button(doc, action),
              if (section == 'accounts' && id != widget.uid)
                button(doc, isLocked ? 'unlock' : 'lock'),
              if (section == 'listings' &&
                  ['active', 'moderated'].contains(state) &&
                  d['hold'] == null)
                button(doc, state == 'active' ? 'hide' : 'restore'),
            ],
          ),
        ],
      ),
    );
  }

  Widget list(Set<String> locked) => StreamBuilder(
    stream: rows,
    builder: (context, s) {
      if (s.hasError || s.data?.metadata.isFromCache == true) {
        return _Retry(widget.reload);
      }
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final counts = <String, int>{};
      final docs = s.requireData.docs.where((doc) {
        final data = doc.data();
        final suspended = locked.contains(doc.id);
        if (!filters.matches(
          section,
          doc.id,
          data,
          suspended,
          ignoreStatus: true,
        )) {
          return false;
        }
        final state = adminStatus(section, data, suspended);
        for (final key in ['all', state]) {
          counts[key] = (counts[key] ?? 0) + 1;
        }
        return filters.status == 'all' || filters.status == state;
      }).toList();
      return ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: docs.length + 1,
        itemBuilder: (context, i) {
          if (i > 0) return row(docs[i - 1], locked);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${sections[section]} · ${docs.length}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              AdminFilterBar(
                section: section,
                filters: filters,
                counts: counts,
                controller: search,
                changed: () => setState(() {}),
              ),
              const SizedBox(height: 12),
              if (docs.isEmpty) const Text('Không có kết quả phù hợp.'),
            ],
          );
        },
      );
    },
  );
  @override
  Widget build(BuildContext context) {
    if (section == 'stats') {
      return StreamBuilder(
        stream: summary,
        builder: (context, s) {
          if (s.hasError || s.data?.metadata.isFromCache == true) {
            return _Retry(widget.reload);
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = s.requireData.data();
          return data == null
              ? const Center(child: Text('Chưa có bản tổng hợp.'))
              : AdminOverview(data);
        },
      );
    }
    if (section == 'accounts') {
      return StreamBuilder(
        stream: locks,
        builder: (context, s) {
          if (s.hasError || s.data?.metadata.isFromCache == true) {
            return _Retry(widget.reload);
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return list({
            for (final d in s.requireData.docs)
              if (d.data()['locked'] == true) d.id,
          });
        },
      );
    }
    return list({});
  }
}

class AdminOverview extends StatelessWidget {
  const AdminOverview(this.data, {super.key});
  final Data data;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final columns = c.maxWidth >= 900
          ? 4
          : c.maxWidth >= 340
          ? 2
          : 1;
      final width = (c.maxWidth - 32 - 12 * (columns - 1)) / columns;
      final months = Map<String, int>.from(data['months'] ?? {});
      final categories = Map<String, int>.from(data['categories'] ?? {});
      final date =
          (data['at'] as Timestamp?)?.toDate().toUtc().add(
            const Duration(hours: 7),
          ) ??
          DateTime.now();
      final period = [
        for (var i = 5; i >= 0; i--)
          DateTime.utc(
            date.year,
            date.month - i,
          ).toIso8601String().substring(0, 7),
      ];
      Widget chart(String heading, Map<String, int> values, Color color) {
        final peak = values.values.fold(1, (a, b) => a > b ? a : b);
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(heading, style: Theme.of(context).textTheme.titleMedium),
                if (values.isEmpty) const Text('Chưa có dữ liệu'),
                for (final e in values.entries) ...[
                  const SizedBox(height: 12),
                  Text('${e.key}  ·  ${e.value}'),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: e.value / peak,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(8),
                    color: color,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  ),
                ],
              ],
            ),
          ),
        );
      }

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.forest,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'RELOOP  /  VKU',
                    style: TextStyle(
                      color: AppColors.lime,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${data['reused']} lượt tái sử dụng',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: AppColors.paper),
                  ),
                  Text(
                    'Tổng hợp lúc ${stamp(data['at'])} (UTC+7)',
                    style: const TextStyle(color: AppColors.mint),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final m in [
                ('accounts', 'Tài khoản', AppColors.mint),
                ('listings', 'Tin chưa xóa', AppColors.lavender),
                ('active', 'Tin công khai', AppColors.peach),
                ('deals', 'Giao dịch', AppColors.lime),
              ])
                SizedBox(
                  width: width,
                  child: Card(
                    margin: EdgeInsets.zero,
                    color: m.$3,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${data[m.$1]}',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: AppColors.forest),
                          ),
                          Text(
                            m.$2,
                            style: const TextStyle(color: AppColors.forest),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final chartCard in [
                chart('Tái sử dụng theo tháng', {
                  for (final k in period) k: months[k] ?? 0,
                }, Theme.of(context).colorScheme.primary),
                chart('Tin theo danh mục', categories, AppColors.coral),
              ])
                SizedBox(
                  width: columns == 4 ? width * 2 + 12 : c.maxWidth - 32,
                  child: chartCard,
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Giao dịch gồm mọi trạng thái. Mỗi giao dịch hoàn tất hoặc đã trả món được tính một lượt tái sử dụng.',
          ),
        ],
      );
    },
  );
}
