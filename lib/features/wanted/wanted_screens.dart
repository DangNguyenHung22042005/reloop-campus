import '../messaging/application/messaging_store.dart';
import '../safety/application/report_store.dart';
import '../marketplace/presentation/item_detail_screen.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/appearance.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../account/application/account_store.dart';
import '../campus/campus_point.dart';
import '../campus/campus_map.dart';
import '../deals/deal_repository.dart';
import '../deals/deal_screens.dart';
import '../marketplace/application/marketplace_store.dart';
import '../marketplace/domain/listing_search.dart';
import '../marketplace/domain/marketplace_models.dart';
import 'wanted.dart';

void _open(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
void _notice(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));
String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';
String _summary(Want w) => [
  needs[w.mode],
  w.category,
  if (w.mode == ExchangeMode.sell) w.limit,
  w.point.label,
  'Đến ${_date(w.expires.subtract(const Duration(seconds: 1)))}',
].join(' · ');

typedef WantedActions = ({MessagingStore chat, ReportStore reports});

class WantedEntry extends StatefulWidget {
  const WantedEntry(
    this.market, {
    super.key,
    required this.actions,
    this.alerts = false,
  });
  final MarketplaceStore market;
  final WantedActions actions;
  final bool alerts;
  @override
  State<WantedEntry> createState() => _WantedEntryState();
}

class _WantedEntryState extends State<WantedEntry> {
  late final repo = WantedStore(widget.market.currentSeller.id);
  late final requests = repo.watch(mine: true);
  late final incoming = repo.offers(true);
  @override
  Widget build(BuildContext context) {
    final enabled =
        AccountStore.instance.extraNotifications['suggestions'] ?? true;
    void go() => _open(context, _Board(repo, widget.market, widget.actions));
    if (!widget.alerts) {
      return Card(
        margin: const EdgeInsets.only(bottom: 18),
        color: context.panel(AppColors.lavender),
        child: ListTile(
          leading: const Icon(Icons.manage_search),
          title: const Text('Tin cần tìm'),
          subtitle: const Text('Đăng nhu cầu hoặc giới thiệu món'),
          trailing: const Icon(Icons.arrow_forward),
          onTap: go,
        ),
      );
    }
    if (!enabled) return const SizedBox.shrink();
    return StreamBuilder(
      stream: requests,
      builder: (context, s) => StreamBuilder(
        stream: incoming,
        builder: (context, t) {
          if (s.hasError || t.hasError) {
            return ListTile(
              title: const Text('Chưa tải được gợi ý. Mở Tin cần tìm'),
              onTap: go,
            );
          }
          final items = widget.market.listings;
          return Column(
            children: [
              for (final w in s.data ?? <Want>[])
                if (w.active)
                  Builder(
                    builder: (context) {
                      final sent = proposed(w, t.data ?? []);
                      final count = items
                          .where(
                            (l) =>
                                w.accepts(l) &&
                                (sent.contains(itemKey(l)) || w.matches(l)),
                          )
                          .length;
                      if (count == 0) return const SizedBox.shrink();
                      return Card(
                        color: context.panel(AppColors.mint),
                        child: ListTile(
                          leading: const Icon(
                            Icons.notifications_active_outlined,
                          ),
                          title: Text('$count món phù hợp với “${w.title}”'),
                          subtitle: const Text('Xem đề xuất và tin phù hợp'),
                          onTap: () => _open(
                            context,
                            _Detail(repo, widget.market, w, widget.actions),
                          ),
                        ),
                      );
                    },
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _Board extends StatefulWidget {
  const _Board(this.repo, this.market, this.actions);
  final WantedStore repo;
  final MarketplaceStore market;
  final WantedActions actions;
  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> {
  bool mine = false;
  ExchangeMode? filter;
  late var feed = widget.repo.watch(open: true);
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  void reload() =>
      setState(() => feed = widget.repo.watch(open: !mine, mine: mine));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tin cần tìm')),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Đăng nhu cầu'),
          onPressed: () => _open(context, WantedForm(widget.repo)),
        ),
      ),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Đang tìm')),
              ButtonSegment(value: true, label: Text('Của tôi')),
            ],
            selected: {mine},
            onSelectionChanged: (v) {
              mine = v.first;
              reload();
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final m in needs.keys)
                ChoiceChip(
                  label: Text(needs[m]!),
                  selected: filter == m,
                  onSelected: (on) => setState(() => filter = on ? m : null),
                ),
            ],
          ),
          const SizedBox(height: 12),
          StreamBuilder(
            stream: feed,
            builder: (context, s) {
              if (s.hasError) {
                return TextButton(
                  onPressed: reload,
                  child: const Text('Không tải được bảng tin · Thử lại'),
                );
              }
              if (s.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              final rows = s.requireData.where(
                (w) =>
                    (mine ? w.owner == widget.repo.uid : w.active) &&
                    (filter == null || filter == w.mode),
              );
              if (rows.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'Chưa có nhu cầu phù hợp. Hãy đăng món bạn đang tìm nhé!',
                    textAlign: TextAlign.center,
                  ),
                );
              }
              return Column(
                children: [
                  for (final w in rows)
                    Card(
                      color: context.panel(
                        w.active ? AppColors.mint : AppColors.lavender,
                      ),
                      child: ListTile(
                        title: Text(
                          w.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          '${_summary(w)}\n${w.label}${w.owner == widget.repo.uid ? ' · Của tôi' : ''}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _open(
                          context,
                          _Detail(
                            widget.repo,
                            widget.market,
                            w,
                            widget.actions,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class WantedForm extends StatefulWidget {
  const WantedForm(this.repo, {super.key, this.old});
  final WantedStore repo;
  final Want? old;
  @override
  State<WantedForm> createState() => _WantedFormState();
}

class _WantedFormState extends State<WantedForm> {
  late final id = widget.old?.id ?? widget.repo.board.doc().id;
  late String title = widget.old?.title ?? '',
      details = widget.old?.details ?? '',
      budget = (widget.old?.budget ?? 0) == 0
          ? ''
          : widget.old!.budget.toString();
  late String category = widget.old?.category ?? campusCategories[1];
  late ExchangeMode mode = widget.old?.mode ?? ExchangeMode.sell;
  late CampusPoint? point = widget.old?.point;
  late DateTime day = widget.old?.active == true
      ? widget.old!.expires.subtract(const Duration(seconds: 1))
      : DateTime.now().add(const Duration(days: 7));
  bool busy = false;
  Future<void> save() async {
    final until = DateTime(day.year, day.month, day.day + 1);
    if (title.trim().isEmpty ||
        point == null ||
        !until.isAfter(DateTime.now())) {
      _notice(context, 'Nhập tên món, chọn điểm gặp và hạn còn hiệu lực.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.repo.save(id, widget.old, {
        'title': title.trim(),
        'details': details.trim(),
        'mode': mode.name,
        'category': category,
        'budget': mode == ExchangeMode.sell ? int.tryParse(budget) ?? 0 : 0,
        'expires': until,
        'place': point!.label,
        'point': point!.data,
      });
      if (mounted) {
        _notice(context, 'Đã lưu tin cần tìm');
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        _notice(
          context,
          'Chưa lưu được. Kiểm tra mạng và phiên bản tin rồi thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.old == null ? 'Đăng nhu cầu' : 'Sửa nhu cầu'),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('Bạn muốn làm gì?'),
          Wrap(
            spacing: 6,
            children: [
              for (final m in needs.keys)
                ChoiceChip(
                  label: Text(needs[m]!),
                  selected: mode == m,
                  onSelected: (_) => setState(() => mode = m),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: title,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Tên món cần tìm'),
            onChanged: (v) => title = v,
          ),
          DropdownButtonFormField(
            initialValue: category,
            decoration: const InputDecoration(labelText: 'Danh mục'),
            items: [
              for (final c in campusCategories.skip(1))
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (c) => category = c!,
          ),
          const SizedBox(height: 16),
          if (mode == ExchangeMode.sell)
            TextFormField(
              key: const ValueKey('budget'),
              initialValue: budget,
              maxLength: 9,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Ngân sách tối đa (đ)',
                hintText: 'Để trống nếu thỏa thuận',
              ),
              onChanged: (v) => budget = v,
            ),
          TextFormField(
            key: const ValueKey('details'),
            initialValue: details,
            maxLength: 800,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: switch (mode) {
                ExchangeMode.swap => 'Món bạn muốn đổi',
                ExchangeMode.borrow => 'Thời gian mượn dự kiến',
                _ => 'Mô tả nhu cầu',
              },
            ),
            onChanged: (v) => details = v,
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month),
            title: const Text('Cần đến hết ngày'),
            subtitle: Text(_date(day)),
            onTap: () async {
              final now = DateTime.now();
              final v = await showDatePicker(
                context: context,
                firstDate: now,
                lastDate: DateTime(now.year + 5, 12, 31),
                initialDate: day.isBefore(now) ? now : day,
              );
              if (v != null && mounted) setState(() => day = v);
            },
          ),
          Text('Điểm gặp', style: Theme.of(context).textTheme.titleMedium),
          CampusPicker(
            value: point?.label ?? '',
            onChanged: (v) => setState(() => point = CampusPoint.named(v)),
          ),
          Text(
            widget.old == null
                ? 'Tin hiển thị công khai trong ứng dụng. Không ghi thông tin riêng tư.'
                : 'Khi lưu thay đổi, người có món cần gửi lại đề xuất.',
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Đang lưu…' : 'Lưu nhu cầu'),
          ),
        ],
      ),
    ),
  );
}

class _Detail extends StatefulWidget {
  const _Detail(this.repo, this.market, this.original, this.actions);
  final WantedStore repo;
  final MarketplaceStore market;
  final WantedActions actions;
  final Want original;
  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  bool get mine => widget.repo.uid == widget.original.owner;
  late var doc = widget.repo.board.doc(widget.original.id).snapshots();
  late var offers = widget.repo.offers(mine);
  bool busy = false;
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action, String message) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
      if (mounted) _notice(context, message);
    } catch (_) {
      if (mounted) {
        _notice(
          context,
          'Không thể lưu. Kiểm tra kết nối, hạn và trạng thái tin rồi thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> close(Want w, bool found) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(found ? 'Đã tìm được món?' : 'Đóng nhu cầu?'),
        content: const Text(
          'Tin sẽ ngừng nhận đề xuất. Các giao dịch đang có vẫn tiếp tục.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (mounted && ok == true) {
      await run(
        () => widget.repo.close(w, found ? 'found' : 'closed'),
        'Đã cập nhật nhu cầu',
      );
    }
  }

  Widget item(Want w, Listing l, bool sent) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              WantedPhoto(l, widget.market, widget.actions),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(l.formattedPrice),
                    Text(l.seller.displayName),
                  ],
                ),
              ),
            ],
          ),
          if (mine) Text(sent ? 'Chủ món đã giới thiệu' : 'Gợi ý theo tên món'),
          Text(l.description, maxLines: 3, overflow: TextOverflow.ellipsis),
          Text(l.location),
          FilledButton.tonal(
            onPressed: busy || (!mine && sent)
                ? null
                : () {
                    if (!w.active) {
                      setState(() {});
                      return;
                    }
                    if (mine) {
                      _open(
                        context,
                        ProposalForm(
                          repo: DealRepository(widget.repo.uid),
                          item: l,
                        ),
                      );
                    } else {
                      run(() => widget.repo.suggest(w, l), 'Đã giới thiệu món');
                    }
                  },
            child: Text(
              mine
                  ? 'Chọn và gửi đề nghị'
                  : sent
                  ? 'Đã giới thiệu'
                  : 'Giới thiệu món này',
            ),
          ),
        ],
      ),
    ),
  );
  Widget retry() => TextButton(
    onPressed: () => setState(() {
      doc = widget.repo.board.doc(widget.original.id).snapshots();
      offers = widget.repo.offers(mine);
    }),
    child: const Text('Chưa tải được · Thử lại'),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chi tiết nhu cầu')),
    body: SafeArea(
      child: StreamBuilder(
        stream: doc,
        builder: (context, s) {
          if (s.hasError) return retry();
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final raw = s.requireData.data();
          if (raw == null) return const Text('Tin không còn tồn tại');
          final w = Want(widget.original.id, raw);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: context.panel(AppColors.mint),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(w.label),
                      Text(
                        w.title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(_summary(w)),
                      if (w.details.isNotEmpty) Text(w.details),
                      DirectionsButton(w.point),
                    ],
                  ),
                ),
              ),
              if (mine && w.status == 'open')
                Wrap(
                  spacing: 6,
                  children: [
                    FilledButton(
                      onPressed: busy ? null : () => close(w, true),
                      child: const Text('Đã tìm được'),
                    ),
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () =>
                                _open(context, WantedForm(widget.repo, old: w)),
                      child: Text(w.active ? 'Sửa tin' : 'Gia hạn'),
                    ),
                    TextButton(
                      onPressed: busy ? null : () => close(w, false),
                      child: const Text('Đóng tin'),
                    ),
                  ],
                ),
              if (!w.active)
                const Text('Tin đã ngừng nhận đề xuất.')
              else ...[
                const SizedBox(height: 12),
                Text(
                  mine ? 'Đề xuất và món phù hợp' : 'Giới thiệu tin của bạn',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                StreamBuilder(
                  stream: offers,
                  builder: (context, t) {
                    if (t.hasError) return retry();
                    if (!t.hasData) return const LinearProgressIndicator();
                    final keys = proposed(w, t.requireData);
                    bool sent(Listing l) => keys.contains(itemKey(l));
                    return ListenableBuilder(
                      listenable: widget.market,
                      builder: (context, _) {
                        final items =
                            (mine
                                    ? widget.market.listings
                                    : widget.market.myListings)
                                .where(
                                  (l) =>
                                      w.accepts(l) &&
                                      (!mine || sent(l) || w.matches(l)),
                                )
                                .toList()
                              ..sort(
                                (a, b) => (sent(b) ? 1 : 0) - (sent(a) ? 1 : 0),
                              );
                        return Column(
                          children: [
                            if (widget.market.busy)
                              const LinearProgressIndicator(),
                            if (items.isEmpty)
                              Text(
                                mine ? 'Chưa có món phù hợp đang hiển thị.' : 'Chỉ có thể giới thiệu món đang đăng đúng danh mục, hình thức và ngân sách.',
                              ),
                            for (final l in items) item(w, l, sent(l)),
                            TextButton(
                              onPressed: widget.market.sync,
                              child: const Text('Làm mới danh sách món'),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    ),
  );
}

void openWantedDetail(
  BuildContext context,
  MarketplaceStore market,
  Want w,
  WantedActions actions,
) => _open(
  context,
  _Detail(WantedStore(market.currentSeller.id), market, w, actions),
);

class WantedPhoto extends StatelessWidget {
  const WantedPhoto(this.item, this.market, this.actions, {super.key});
  final Listing item;
  final MarketplaceStore market;
  final WantedActions actions;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Xem chi tiết ${item.title}',
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _open(
        context,
        ItemDetailScreen(
          listing: item,
          store: market,
          messagingStore: actions.chat,
          reportStore: actions.reports,
        ),
      ),
      child: ProductPhoto(imageUrl: item.thumbnail, width: 72, height: 76),
    ),
  );
}
