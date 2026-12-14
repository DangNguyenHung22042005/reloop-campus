import 'dart:ui' as ui;

import 'package:share_plus/share_plus.dart';

import 'green.dart';
import '../campus/campus_point.dart';
import '../campus/campus_map.dart';
import '../../core/theme/appearance.dart';
import '../../core/widgets/loading_surface.dart';

import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/product_photo.dart';
import '../../core/widgets/v2_components.dart';
import '../account/presentation/appointment_screens.dart';
import '../marketplace/domain/marketplace_models.dart';
import 'deal_repository.dart';
import 'community.dart';

import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
part 'community_screens.dart';
part 'green_screens.dart';
part 'handoff_screens.dart';

Widget _glyph(String name, {bool light = false}) => SvgPicture.asset(
  'assets/deals/$name.svg',
  colorFilter: ColorFilter.mode(
    light ? AppColors.lime : AppColors.navy,
    BlendMode.srcIn,
  ),
);

void openDeal(BuildContext context, DealRepository repo, String id) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => DealDetail(repo: repo, id: id),
    ),
  );
}

class _Page extends StatelessWidget {
  const _Page(
    this.title,
    this.children, {
    this.actions = const [],
    this.offer = false,
    this.section,
    this.green = false,
  });
  final String title;
  final List<Widget> children, actions;
  final bool offer, green;
  final String? section;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.night
        ? context.backdrop
        : green
        ? const Color(0xffe8f4e3)
        : offer
        ? AppColors.lavenderPaper
        : AppColors.paper,
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        children: [
          Row(
            children: [
              IconButton.filledTonal(
                style: IconButton.styleFrom(backgroundColor: AppColors.cream),
                onPressed: () => Navigator.maybePop(context),
                icon: _glyph('back'),
              ),
              const SizedBox(width: 12),
              if (title == 'Lịch sử giao dịch') ...[
                _glyph('spark', light: context.night),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  section ??
                      (offer ? 'RELOOP / ĐỀ NGHỊ' : 'RELOOP / GIAO DỊCH'),
                  style: V2Typography.eyebrow.copyWith(
                    color: context.palette.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: V2Typography.display.copyWith(
              fontSize: 35,
              color: context.palette.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
    bottomNavigationBar: actions.isEmpty
        ? null
        : V2ActionBar(
            child: Row(
              children: [
                for (final action in actions) ...[
                  if (action != actions.first) const SizedBox(width: 10),
                  Expanded(child: action),
                ],
              ],
            ),
          ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(
    this.title,
    this.detail, {
    this.color = AppColors.cream,
    this.image,
    this.icon,
    this.tap,
    this.avatar,
  });
  final String title, detail;
  final Color color;
  final String? image, avatar;
  final IconData? icon;
  final VoidCallback? tap;
  @override
  Widget build(BuildContext context) {
    final dark = color == AppColors.forest;
    final toned = context.night && !dark && color != AppColors.lime;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: toned ? context.panel(color) : color,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: EdgeInsets.all(dark ? 18 : 12),
            child: Row(
              children: [
                if (avatar != null) ...[
                  V2Avatar(label: title, imageUrl: avatar!, size: 48),
                  const SizedBox(width: 10),
                ] else if (image != null)
                  ProductPhoto(
                    imageUrl: Listing.thumbnailFor(image!),
                    width: 48,
                    height: 48,
                    borderRadius: 12,
                  )
                else if (icon != null)
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: dark ? AppColors.green : AppColors.paper,
                    child: _glyph(switch (icon) {
                      Icons.location_on_outlined ||
                      Icons.place_outlined => 'pin',
                      Icons.done => 'criterion',
                      Icons.star_outline => 'star',
                      Icons.menu_book => 'book',
                      Icons.warning_amber => 'warn',
                      Icons.eco => 'leaf',
                      Icons.workspace_premium => 'badge',
                      Icons.calendar_month ||
                      Icons.calendar_today => 'calendar',
                      Icons.payments_outlined => 'cash',
                      Icons.schedule => 'clock',
                      Icons.check_circle_outline => 'check',
                      Icons.swap_horiz => 'swap',
                      Icons.shield_outlined => 'shield',
                      Icons.forum_outlined => 'chat',
                      Icons.close => 'x',
                      _ => 'bag',
                    }, light: dark),
                  ),
                if (image != null || icon != null) const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: dark ? 19 : 15,
                          fontWeight: FontWeight.w800,
                          color: dark
                              ? AppColors.lime
                              : toned
                              ? context.palette.onSurface
                              : AppColors.forest,
                        ),
                      ),
                      if (detail.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          detail,
                          style: TextStyle(
                            fontSize: 13,
                            color: dark
                                ? AppColors.cream
                                : toned
                                ? context.palette.onSurfaceVariant
                                : AppColors.navy,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (tap != null) _glyph('chev', light: toned || dark),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DealHistory extends StatefulWidget {
  const DealHistory({super.key, required this.repo, this.listing, this.peer});
  final DealRepository repo;
  final String? listing, peer;
  @override
  State<DealHistory> createState() => _DealHistoryState();
}

class _DealHistoryState extends State<DealHistory> {
  late var stream = widget.repo.inbox();
  int filter = 0;
  @override
  Widget build(BuildContext context) => _Page('Lịch sử giao dịch', [
    const Text('Theo dõi đề nghị, lịch hẹn và giao nhận trong khuôn viên.'),
    const SizedBox(height: 14),
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final e in [
            'Tất cả',
            'Đề nghị',
            'Đang hẹn',
            'Hoàn tất',
            'Đã hủy',
          ].indexed)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(e.$2),
                selected: filter == e.$1,
                showCheckmark: false,
                selectedColor: AppColors.lime,
                labelStyle: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
                backgroundColor: [
                  AppColors.cream,
                  AppColors.lavender,
                  AppColors.mint,
                  AppColors.lavender,
                  AppColors.peach,
                ][e.$1],
                onSelected: (_) => setState(() => filter = e.$1),
              ),
            ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    StreamBuilder(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return TextButton.icon(
            onPressed: () => setState(() => stream = widget.repo.inbox()),
            icon: const Icon(Icons.refresh),
            label: const Text('Chưa tải được giao dịch. Thử lại'),
          );
        }
        if (!snap.hasData) return const LoadingSurface();
        final rows = snap.data!.where(
          (d) =>
              (widget.listing == null || d.data['listing'] == widget.listing) &&
              (widget.peer == null ||
                  d.data['members'].contains(widget.peer)) &&
              switch (filter) {
                1 => d.state.pending,
                2 => !d.state.pending && !d.state.ended,
                3 => d.state.success,
                4 => d.state.ended && !d.state.success,
                _ => true,
              },
        );
        return Column(
          children: [
            if (rows.isEmpty)
              const _Tile(
                'Chưa có giao dịch phù hợp',
                'Mở chi tiết món để gửi đề nghị.',
                color: AppColors.mint,
                icon: Icons.forum_outlined,
              ),
            for (final d in rows)
              _Tile(
                d.title,
                '${d.buyer == widget.repo.uid ? 'Bạn đề nghị' : 'Bạn đăng tin'} · ${d.state.pending && d.actor != widget.repo.uid ? 'Chờ bạn phản hồi' : d.state.label}\n${d.terms}',
                image: d.data['image'],
                color: d.state.success
                    ? AppColors.lavender
                    : d.state.ended
                    ? AppColors.peach
                    : d.state.pending
                    ? AppColors.lime
                    : AppColors.mint,
                tap: () => openDeal(context, widget.repo, d.id),
              ),
          ],
        );
      },
    ),
    if (widget.listing == null)
      _Tile(
        'Đánh giá của tôi',
        'Xem nhận xét và các giao dịch chờ đánh giá',
        icon: Icons.star_outline,
        color: AppColors.lime,
        tap: () => _go(context, ReviewInbox(widget.repo)),
      ),
    if (widget.listing == null)
      _Tile(
        'Lịch hẹn trước V2.6',
        'Xem lịch đã lưu từ phiên bản cũ',
        icon: Icons.calendar_month,
        tap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AppointmentHistoryScreen()),
        ),
      ),
  ]);
}

Future<DateTime?> _pick(BuildContext context, DateTime? current) async {
  final now = DateTime.now();
  final date = await showDatePicker(
    context: context,
    firstDate: now,
    initialDate: current != null && current.isAfter(now) ? current : now,
    lastDate: DateTime(now.year + 3),
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(
      current ?? now.add(const Duration(hours: 1)),
    ),
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

void _error(BuildContext c, Object e) {
  final message = e is StateError
      ? e.message
      : e is TimeoutException
      ? 'Chưa nhận xác nhận. Kiểm tra lịch sử trước khi thử lại.'
      : 'Không thể lưu. Món có thể đã được giữ, thay đổi hoặc giao dịch đã chuyển bước. Kiểm tra lịch sử.';
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class ProposalForm extends StatefulWidget {
  const ProposalForm({super.key, required this.repo, required this.item})
    : deal = null;
  const ProposalForm.reply({super.key, required this.repo, required this.deal})
    : item = null;
  final DealRepository repo;
  final Listing? item;
  final Deal? deal;
  @override
  State<ProposalForm> createState() => _ProposalFormState();
}

class _ProposalFormState extends State<ProposalForm> {
  Deal? get d => widget.deal;
  Listing? get item => widget.item;
  late final id = d?.id ?? widget.repo.newId();
  late final mode = d?.mode ?? item!.exchangeModes.first;
  late final price = TextEditingController(
    text: (d?.data['price'] ?? item?.price ?? 0).toString(),
  );
  late final note = TextEditingController(text: d?.data['note'] ?? '');
  late DateTime? due = d?.date('due');
  bool busy = false;
  @override
  void dispose() {
    price.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final amount = mode == ExchangeMode.sell
          ? int.tryParse(price.text) ?? 0
          : 0;
      if (mode == ExchangeMode.sell && amount <= 0) {
        throw StateError('Nhập giá đề nghị lớn hơn 0đ.');
      }
      if (mode == ExchangeMode.swap && note.text.trim().isEmpty) {
        throw StateError('Hãy mô tả món muốn đổi.');
      }
      if (mode == ExchangeMode.borrow &&
          (due == null || !due!.isAfter(DateTime.now()))) {
        throw StateError('Chọn hạn trả trong tương lai.');
      }
      final fields = {
        'price': amount,
        'note': note.text.trim(),
        'due': due == null ? null : Timestamp.fromDate(due!),
      };
      if (d == null) {
        await widget.repo.offer(id, item!, fields);
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => DealDetail(repo: widget.repo, id: id),
            ),
          );
        }
      } else {
        if (fields.entries.every((e) => d!.data[e.key] == e.value)) {
          throw StateError('Hãy thay đổi giá hoặc điều kiện.');
        }
        await widget.repo.act(d!, DealState.counter, fields);
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) _error(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _Page(
    d == null ? 'Gửi đề nghị' : 'Trả giá',
    [
      _Tile(
        item?.title ?? d!.title,
        item != null
            ? '${item!.seller.displayName} · ${item!.primaryModeLabel} ${mode == ExchangeMode.sell ? item!.formattedPrice : ''}'
            : d!.terms,
        image: item?.thumbnail ?? d!.data['image'],
      ),
      _Tile(
        d == null ? 'Đề nghị đang chọn' : 'Phương án mới',
        switch (mode) {
          ExchangeMode.sell => 'Mua · ${money(int.tryParse(price.text) ?? 0)}',
          ExchangeMode.swap => 'Đổi · ${item?.swapFor ?? d!.data['note']}',
          ExchangeMode.giveAway => 'Nhận tặng · Miễn phí',
          ExchangeMode.borrow =>
            'Mượn · ${item?.loanPeriod ?? 'Thỏa thuận hạn trả'}',
        },
        color: AppColors.lime,
        icon: mode == ExchangeMode.swap ? Icons.swap_horiz : Icons.shopping_bag,
      ),
      if (mode == ExchangeMode.sell) ...[
        TextField(
          controller: price,
          maxLength: 12,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Giá đề nghị (đ)',
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),
        const _Tile(
          'Tiền mặt khi gặp',
          'Kiểm tra món trước khi trả tiền.',
          icon: Icons.payments_outlined,
          color: AppColors.mint,
        ),
      ],
      if (mode == ExchangeMode.borrow) ...[
        _Tile(
          'Hạn trả',
          due == null ? 'Chọn ngày và giờ' : dateLabel(due!),
          icon: Icons.calendar_month,
          color: AppColors.mint,
          tap: () async {
            final time = await _pick(context, due);
            if (time != null && mounted) setState(() => due = time);
          },
        ),
        if (item != null) _Tile('Điều kiện trả', item!.returnTerms),
      ],
      TextField(
        controller: note,
        maxLength: 240,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: mode == ExchangeMode.swap
              ? 'Món đề nghị đổi'
              : 'Lời nhắn hoặc điều kiện',
        ),
      ),
      const _Tile(
        'Gặp trực tiếp',
        'Món chỉ được giữ khi bên nhận chấp nhận đề nghị.',
        color: AppColors.lavender,
        icon: Icons.shield_outlined,
      ),
    ],
    offer: true,
    actions: [
      V2Button(
        label: 'Hủy',
        color: AppColors.cream,
        onPressed: busy ? null : () => Navigator.pop(context),
      ),
      FilledButton(
        onPressed: busy ? null : submit,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.lime,
          foregroundColor: AppColors.forest,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _glyph('right'),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                busy
                    ? 'Đang gửi…'
                    : d == null
                    ? 'Gửi đề nghị'
                    : 'Gửi trả giá',
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class ScheduleForm extends StatefulWidget {
  const ScheduleForm({super.key, required this.deal, required this.repo});
  final Deal deal;
  final DealRepository repo;
  @override
  State<ScheduleForm> createState() => _ScheduleFormState();
}

class _ScheduleFormState extends State<ScheduleForm> {
  late DateTime? time = widget.deal.date('meeting');
  late final place = TextEditingController(text: widget.deal.data['place']);
  bool review = false, busy = false;
  @override
  void dispose() {
    place.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    try {
      final due = widget.deal.date('due');
      if (time == null ||
          !time!.isAfter(DateTime.now()) ||
          (due != null && !time!.isBefore(due))) {
        throw StateError(
          'Chọn giờ gặp trong tương lai và trước hạn trả nếu mượn.',
        );
      }
      if (place.text.trim().isEmpty) {
        throw StateError('Chọn điểm hẹn công cộng.');
      }
      if (!review) {
        setState(() => review = true);
        return;
      }
      setState(() => busy = true);
      await widget.repo.act(widget.deal, DealState.proposed, {
        'meeting': Timestamp.fromDate(time!),
        'place': place.text.trim(),
        'campusPoint': CampusPoint.named(place.text.trim())?.data,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _error(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _Page(
    review ? 'Xem lại đề xuất' : 'Chọn giờ và điểm hẹn',
    [
      _Tile(
        widget.deal.title,
        widget.deal.terms,
        image: widget.deal.data['image'],
      ),
      _Tile(
        place.text.isEmpty ? 'Điểm hẹn' : place.text,
        time == null ? 'Chưa chọn giờ' : dateLabel(time!),
        color: AppColors.mint,
        icon: Icons.location_on_outlined,
      ),
      if (!review) ...[
        _Tile(
          'Chọn ngày giờ',
          time == null ? 'Mở lịch' : dateLabel(time!),
          icon: Icons.schedule,
          tap: () async {
            final t = await _pick(context, time);
            if (t != null && mounted) setState(() => time = t);
          },
        ),
        CampusPicker(
          value: place.text,
          onChanged: (v) => setState(() => place.text = v),
        ),
      ] else
        const _Tile(
          'Cần cả hai bên đồng ý',
          'Lịch chỉ được chốt khi bên kia xác nhận.',
          icon: Icons.shield_outlined,
        ),
    ],
    actions: [
      V2Button(
        label: review ? 'Sửa' : 'Hủy',
        color: AppColors.cream,
        onPressed: busy
            ? null
            : () {
                if (review) {
                  setState(() => review = false);
                } else {
                  Navigator.pop(context);
                }
              },
      ),
      V2Button(
        label: busy
            ? 'Đang lưu…'
            : review
            ? 'Gửi lịch'
            : 'Xem lại',
        onPressed: busy ? null : submit,
      ),
    ],
  );
}

String actionLabel(DealState action) => switch (action) {
  DealState.accepted => 'Chấp nhận',
  DealState.counter => 'Trả giá hoặc đổi điều kiện',
  DealState.rejected => 'Từ chối',
  DealState.withdrawn => 'Rút đề nghị',
  DealState.proposed => 'Đề xuất lịch',
  DealState.scheduled => 'Chốt lịch',
  DealState.cancelled => 'Hủy lịch',
  DealState.handed => 'Tôi đã giao',
  DealState.borrowed || DealState.completed => 'Tôi đã nhận',
  DealState.returning => 'Tôi đã trả',
  DealState.returned => 'Đã nhận lại',
  _ => action.label,
};

class DealDetail extends StatefulWidget {
  const DealDetail({super.key, required this.repo, required this.id});
  final DealRepository repo;
  final String id;
  @override
  State<DealDetail> createState() => _DealDetailState();
}

class _DealDetailState extends State<DealDetail> {
  late var stream = widget.repo.watch(widget.id);
  late var history = widget.repo.events(widget.id);
  bool busy = false;

  Future<void> act(Deal deal, DealState next) async {
    if (busy) return;
    if (next == DealState.counter || next == DealState.proposed) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => next == DealState.counter
              ? ProposalForm.reply(repo: widget.repo, deal: deal)
              : ScheduleForm(repo: widget.repo, deal: deal),
        ),
      );
      return;
    }
    final label = actionLabel(next);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$label?'),
        content: Text(switch (next) {
          DealState.accepted =>
            'Giữ riêng ${deal.title} cho giao dịch này.\n${deal.terms}',
          DealState.cancelled =>
            'Cả hai sẽ thấy lịch bị hủy và món sẽ hiển thị lại.',
          DealState.scheduled =>
            '${deal.data['place']} · ${dateLabel(deal.date('meeting')!)}',
          DealState.rejected ||
          DealState.withdrawn => 'Đề nghị này sẽ kết thúc.',
          _ => 'Chỉ xác nhận sau khi đã trực tiếp giao hoặc nhận món. Thao tác này không chuyển tiền.',
        }),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true || busy) return;
    setState(() => busy = true);
    try {
      await widget.repo.act(deal, next);
    } catch (e) {
      if (mounted) _error(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _Page('Giao dịch', [
          const Text('Không thể mở giao dịch với tài khoản này.'),
          TextButton(
            onPressed: () => setState(() {
              stream = widget.repo.watch(widget.id);
              history = widget.repo.events(widget.id);
            }),
            child: const Text('Thử lại'),
          ),
        ]);
      }
      if (!snapshot.hasData) {
        return const _Page('Giao dịch', [LoadingSurface()]);
      }
      final d = snapshot.data!, uid = widget.repo.uid;
      final options = d.actions(uid);
      final first = options.firstOrNull;
      final last = options.length > 1 ? options.last : null;
      final time = d.date('meeting');
      final other = uid == d.buyer ? d.seller : d.buyer;
      return _Page(
        d.state.pending
            ? (d.actor == uid
                  ? 'Đã gửi đề nghị'
                  : d.state == DealState.counter
                  ? 'Phản hồi trả giá'
                  : 'Nhận đề nghị')
            : d.state.ended
            ? d.state.label
            : 'Chi tiết giao dịch',
        [
          if (d.state.success)
            _Tile(
              d.state == DealState.returned ? 'Đã trả món' : 'Đã giao nhận',
              'Một món đồ được dùng tiếp.',
              color: AppColors.forest,
              icon: Icons.check_circle_outline,
            ),
          _Tile(d.title, d.terms, image: d.data['image']),
          _Partner(
            key: ValueKey(other),
            repo: widget.repo,
            uid: other,
            role: uid == d.buyer ? 'Người đăng' : 'Người đề nghị',
          ),
          if (d.state == DealState.handed)
            _Tile(
              uid == d.seller ? 'Tạo QR giao nhận' : 'Quét QR nhận món',
              uid == d.seller ? 'Đưa mã cho người nhận tại điểm hẹn.' : 'Quét và đối chiếu trước khi xác nhận. Bạn vẫn có thể nhận thủ công.',
              icon: Icons.qr_code_scanner,
              color: AppColors.lime,
              tap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HandoffScreen(widget.repo, d),
                ),
              ),
            ),
          if (d.state == DealState.scheduled)
            const Text(
              'Sau khi chủ món chọn “Tôi đã giao”, hai bên có thể dùng QR hoặc xác nhận thủ công.',
            ),
          _FeedbackActions(repo: widget.repo, deal: d),
          if (d.data['note'] != '' && d.mode != ExchangeMode.swap)
            _Tile('Lời nhắn', d.data['note'], color: AppColors.lavender),
          if (!d.state.success)
            _Tile(
              d.state.label,
              time != null
                  ? '${d.data['place']} · ${dateLabel(time)}'
                  : d.state.pending
                  ? (uid == d.actor
                        ? 'Đang chờ bên kia phản hồi.'
                        : 'Đến lượt bạn phản hồi.')
                  : d.state == DealState.accepted
                  ? 'Hai bên cùng thống nhất thời gian và địa điểm.'
                  : 'Đề nghị đã kết thúc.',
              color: time == null ? AppColors.lime : AppColors.forest,
              icon: d.state.ended
                  ? Icons.close
                  : time == null
                  ? Icons.forum_outlined
                  : Icons.location_on_outlined,
            ),
          if (time != null && !d.state.ended)
            if (CampusPoint.decode(d.data['campusPoint'], d.data['place'])
                case final CampusPoint p)
              DirectionsButton(p),
          if (d.mode == ExchangeMode.sell)
            _Tile(
              'Tiền mặt khi gặp',
              'Xác nhận giao nhận không xác nhận thanh toán.',
              color: AppColors.lavender,
              icon: Icons.payments_outlined,
            ),
          if (options.contains(DealState.counter))
            _Tile(
              actionLabel(DealState.counter),
              'Gửi phương án mới cho bên kia.',
              icon: Icons.swap_horiz,
              tap: () => act(d, DealState.counter),
            ),
          if (options.contains(DealState.proposed) &&
              first != DealState.proposed)
            _Tile(
              'Đổi lịch hẹn',
              'Bên kia cần xác nhận lại.',
              icon: Icons.calendar_today,
              tap: () => act(d, DealState.proposed),
            ),
          if (d.state.pending)
            const Text(
              'Nếu tin đã thay đổi hoặc món đã được giữ, hãy rút hoặc từ chối đề nghị này. Bạn có thể gửi đề nghị mới khi tin hiển thị lại.',
            ),
          if (!d.state.ended && options.isEmpty)
            const _Tile(
              'Đang chờ bên kia xác nhận',
              'Bạn có thể quay lại từ Lịch sử giao dịch.',
              color: AppColors.mint,
            ),
          if (d.state == DealState.proposed && d.actor == uid)
            const Text(
              'Đang chờ bên kia chốt lịch. Bạn vẫn có thể đề xuất giờ khác.',
            ),
          if (busy) const LinearProgressIndicator(),
          const SizedBox(height: 14),
          Text(
            'LỊCH SỬ THAY ĐỔI',
            style: V2Typography.eyebrow.copyWith(
              color: context.palette.primary,
            ),
          ),
          const SizedBox(height: 10),
          StreamBuilder(
            stream: history,
            builder: (context, s) {
              if (s.hasError) {
                return TextButton(
                  onPressed: () =>
                      setState(() => history = widget.repo.events(widget.id)),
                  child: const Text('Thử tải lại lịch sử'),
                );
              }
              if (!s.hasData) return const LoadingSurface();
              return Column(
                children: [
                  for (final event in s.data!)
                    if (event.state == DealState.completed ||
                        event.state == DealState.borrowed)
                      _Tile(
                        'Biên nhận giao nhận',
                        event.data.containsKey('handoffCode')
                            ? 'Xác nhận bằng QR'
                            : 'Xác nhận thủ công',
                        icon: Icons.receipt_long,
                        color: AppColors.mint,
                        tap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => _receipt(event)),
                        ),
                      ),
                  for (final e in s.data!)
                    _Tile(
                      '${e.actor == uid ? 'Bạn' : 'Đối tác'} · ${e.state.label}',
                      [
                        dateLabel(e.date('at')!),
                        if (e.state.pending) e.terms,
                        if (e.state.pending &&
                            e.mode != ExchangeMode.swap &&
                            e.data['note'] != '')
                          e.data['note'],
                        if (e.state == DealState.proposed)
                          '${e.data['place']} · ${dateLabel(e.date('meeting')!)}',
                      ].join('\n'),
                      color: e.actor == uid ? AppColors.mint : AppColors.cream,
                    ),
                ],
              );
            },
          ),
        ],
        offer: d.state.pending,
        actions: [
          if (last != null)
            V2Button(
              label: actionLabel(last),
              color: AppColors.cream,
              onPressed: busy ? null : () => act(d, last),
            ),
          if (first != null)
            V2Button(
              label: time != null && first == DealState.proposed
                  ? 'Đổi lịch'
                  : actionLabel(first),
              onPressed: busy ? null : () => act(d, first),
            )
          else
            V2Button(
              label: 'Quay lại',
              onPressed: () => Navigator.pop(context),
            ),
        ],
      );
    },
  );
}

class _Partner extends StatefulWidget {
  const _Partner({
    super.key,
    required this.uid,
    required this.role,
    required this.repo,
  });
  final DealRepository repo;
  final String uid, role;
  @override
  State<_Partner> createState() => _PartnerState();
}

class _PartnerState extends State<_Partner> {
  late final public = widget.repo.person(widget.uid);
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: public,
    builder: (_, s) {
      final data = s.data;
      return _Tile(
        data?['displayName'] ?? 'Thành viên ReLoop',
        widget.role,
        color: AppColors.mint,
        avatar: data?['avatarUrl'] ?? '',
      );
    },
  );
}
