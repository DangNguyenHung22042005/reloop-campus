import '../../../core/theme/appearance.dart';

import 'package:flutter/material.dart';

import '../../../core/widgets/product_photo.dart';
import '../../marketplace/domain/marketplace_models.dart';
import '../application/account_store.dart';
import 'account_screens.dart';

String modeLabel(ExchangeMode m) => switch (m) {
  ExchangeMode.sell => 'Mua',
  ExchangeMode.giveAway => 'Nhận tặng',
  ExchangeMode.swap => 'Trao đổi',
  ExchangeMode.borrow => 'Mượn',
};

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.listing});
  final Listing listing;
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _location = TextEditingController(text: 'Sảnh thư viện trường');
  late ExchangeMode _mode = widget.listing.exchangeModes.first;
  String _payment = 'Tiền mặt khi gặp';
  DateTime? _date;
  TimeOfDay? _time;
  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  String get _when => _date == null || _time == null
      ? 'Chọn ngày và giờ'
      : '${_date!.day}/${_date!.month}/${_date!.year} · ${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}';
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime:
          _time ?? TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (t != null && mounted) {
      setState(() {
        _date = d;
        _time = t;
      });
    }
  }

  void _review() {
    if (!_form.currentState!.validate()) return;
    if (_date == null || _time == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Hãy chọn thời gian gặp.')));
      return;
    }
    final when = DateTime(
      _date!.year,
      _date!.month,
      _date!.day,
      _time!.hour,
      _time!.minute,
    );
    if (!when.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hãy chọn thời gian trong tương lai.')),
      );
      return;
    }
    openAccountPage(
      context,
      AppointmentReviewScreen(
        listing: widget.listing,
        mode: modeLabel(_mode),
        location: _location.text.trim(),
        when: _when,
        payment: _mode == ExchangeMode.sell
            ? _payment
            : 'Không thanh toán qua ứng dụng',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AccountPage(
    title: 'Đặt lịch giao dịch',
    children: [
      const InfoCard(
        icon: Icons.handshake_outlined,
        title: 'Hẹn gặp, kiểm tra, trao đổi',
        text: 'Người bán sẽ nhận thông báo về giờ và địa điểm bạn chọn. Không phát sinh thanh toán.',
      ),
      _ProductSummary(
        title: widget.listing.title,
        price: widget.listing.formattedPrice,
        image: widget.listing.imageUrls.first,
      ),
      const SizedBox(height: 24),
      Text('1. Hình thức', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final m in widget.listing.exchangeModes)
            ChoiceChip(
              label: Text(modeLabel(m)),
              selected: _mode == m,
              onSelected: (_) => setState(() => _mode = m),
            ),
        ],
      ),
      const SizedBox(height: 24),
      Text(
        '2. Điểm hẹn & thời gian',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      Form(
        key: _form,
        child: TextFormField(
          controller: _location,
          maxLength: 150,
          decoration: const InputDecoration(
            labelText: 'Địa điểm công cộng',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          validator: (v) =>
              v == null || v.trim().length < 5 ? 'Nhập điểm hẹn cụ thể' : null,
        ),
      ),
      Card(
        child: ListTile(
          leading: Icon(
            Icons.calendar_month_outlined,
            color: context.palette.primary,
          ),
          title: Text(_when),
          trailing: const Icon(Icons.chevron_right),
          onTap: _pickDate,
        ),
      ),
      const SizedBox(height: 24),
      if (_mode == ExchangeMode.sell) ...[
        Text(
          '3. Cách thanh toán dự kiến',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _payment,
          isExpanded: true,
          items: const [
            DropdownMenuItem(
              value: 'Tiền mặt khi gặp',
              child: Text('Tiền mặt khi gặp'),
            ),
            DropdownMenuItem(
              value: 'Thỏa thuận khi gặp',
              child: Text('Thỏa thuận khi gặp'),
            ),
          ],
          onChanged: (v) => setState(() => _payment = v!),
          decoration: const InputDecoration(labelText: 'Thanh toán trực tiếp'),
        ),
        const SizedBox(height: 12),
        Text(
          'Không chuyển tiền hoặc nhập thông tin ngân hàng trong bản demo.',
          style: TextStyle(color: context.palette.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
      ],
      FilledButton(onPressed: _review, child: const Text('Xem lại lịch hẹn')),
    ],
  );
}

class _ProductSummary extends StatelessWidget {
  const _ProductSummary({
    required this.title,
    required this.price,
    required this.image,
  });
  final String title, price, image;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ProductPhoto(
            imageUrl: image,
            width: 74,
            height: 74,
            borderRadius: 14,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  price,
                  style: TextStyle(
                    color: context.positive,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class AppointmentReviewScreen extends StatefulWidget {
  const AppointmentReviewScreen({
    super.key,
    required this.listing,
    required this.mode,
    required this.location,
    required this.when,
    required this.payment,
  });
  final Listing listing;
  final String mode, location, when, payment;
  @override
  State<AppointmentReviewScreen> createState() =>
      _AppointmentReviewScreenState();
}

class _AppointmentReviewScreenState extends State<AppointmentReviewScreen> {
  bool _busy = false;
  final _appointmentId = DateTime.now().microsecondsSinceEpoch.toString();
  Future<void> _confirm() async {
    if (_busy) return;
    setState(() => _busy = true);
    final a = DemoAppointment(
      id: _appointmentId,
      sellerUid: widget.listing.seller.id,
      listing: widget.listing.id,
      title: widget.listing.title,
      price: widget.listing.formattedPrice,
      image: widget.listing.imageUrls.first,
      seller: widget.listing.seller.displayName,
      location: widget.location,
      when: widget.when,
      payment: widget.payment,
      mode: widget.mode,
    );
    final store = AccountStore.instance;
    try {
      await store.recordAppointment(a);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => AppointmentSuccessScreen(appointment: a),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không lưu được lịch hẹn. Thử lại nhé.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => AccountPage(
    title: 'Xem lại lịch hẹn',
    children: [
      _ProductSummary(
        title: widget.listing.title,
        price: widget.listing.formattedPrice,
        image: widget.listing.imageUrls.first,
      ),
      const SizedBox(height: 20),
      _InfoLine('Người bán', widget.listing.seller.displayName),
      _InfoLine('Hình thức', widget.mode),
      _InfoLine('Điểm hẹn', widget.location),
      _InfoLine('Thời gian', widget.when),
      _InfoLine('Thanh toán', widget.payment),
      const SizedBox(height: 20),
      const InfoCard(
        icon: Icons.info_outline,
        title: 'Đề xuất lịch hẹn',
        text: 'Lịch hẹn được lưu trong tài khoản của bạn. Hãy nhắn tin với người bán để thống nhất lịch hẹn thật.',
      ),
      FilledButton(
        onPressed: _busy ? null : _confirm,
        child: Text(_busy ? 'Đang lưu...' : 'Xác nhận lưu lịch hẹn'),
      ),
    ],
  );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: context.palette.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 5),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        const Divider(),
      ],
    ),
  );
}

class AppointmentSuccessScreen extends StatelessWidget {
  const AppointmentSuccessScreen({super.key, required this.appointment});
  final DemoAppointment appointment;
  @override
  Widget build(BuildContext context) => AccountPage(
    title: 'Đã lưu lịch hẹn',
    children: [
      const SizedBox(height: 40),
      Icon(Icons.check_circle_rounded, size: 88, color: context.positive),
      const SizedBox(height: 24),
      Text(
        'Sẵn sàng cho vòng đời mới!',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 12),
      const Text(
        'Đã lưu lịch hẹn. Hãy nhắn người bán để xác nhận trước khi đến.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 30),
      FilledButton(
        onPressed: () => Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => AppointmentDetailScreen(appointment: appointment),
          ),
        ),
        child: const Text('Xem lịch hẹn'),
      ),
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
        child: const Text('Về trang chính'),
      ),
    ],
  );
}

class AppointmentHistoryScreen extends StatefulWidget {
  const AppointmentHistoryScreen({super.key});
  @override
  State<AppointmentHistoryScreen> createState() =>
      _AppointmentHistoryScreenState();
}

class _AppointmentHistoryScreenState extends State<AppointmentHistoryScreen> {
  String _filter = 'all';
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AccountStore.instance,
    builder: (context, _) {
      final items = AccountStore.instance.appointments
          .where((a) => _filter == 'all' || a.status == _filter)
          .toList();
      return AccountPage(
        title: 'Lịch hẹn trước V2.6',
        children: [
          const InfoCard(
            icon: Icons.receipt_long_outlined,
            title: 'Những cuộc hẹn của bạn',
            text: 'Xem thời gian, địa điểm và trạng thái các lịch bạn đã đặt.',
          ),
          if (AccountStore.instance.hasAppointmentSyncError)
            TextButton(
              onPressed: AccountStore.instance.syncAppointments,
              child: const Text('Thử đồng bộ lịch hẹn'),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in [
                ('all', 'Tất cả'),
                ('scheduled', 'Đã đặt lịch'),
                ('completed', 'Hoàn tất'),
                ('cancelled', 'Đã hủy'),
              ])
                ChoiceChip(
                  label: Text(f.$2),
                  selected: _filter == f.$1,
                  onSelected: (_) => setState(() => _filter = f.$1),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (items.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(
                    Icons.event_note_outlined,
                    size: 60,
                    color: context.palette.onSurfaceVariant,
                  ),
                  SizedBox(height: 16),
                  Text('Chưa có lịch hẹn trong mục này'),
                  SizedBox(height: 8),
                  Text(
                    'Bạn chưa lưu lịch hẹn nào ở phiên bản cũ.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          for (final a in items)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                leading: ProductPhoto(
                  imageUrl: a.image,
                  width: 56,
                  height: 56,
                  borderRadius: 12,
                ),
                title: Text(a.title),
                subtitle: Text('${a.statusLabel} · ${a.when}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openAccountPage(
                  context,
                  AppointmentDetailScreen(appointment: a),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class AppointmentDetailScreen extends StatelessWidget {
  const AppointmentDetailScreen({super.key, required this.appointment});
  final DemoAppointment appointment;
  Future<void> _change(BuildContext context, String status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          status == 'completed' ? 'Hoàn tất giao dịch?' : 'Hủy lịch hẹn?',
        ),
        content: Text(
          appointment.sellerUid.isEmpty
              ? 'Lịch cũ chỉ cập nhật trong tài khoản của bạn.'
              : 'Người bán sẽ nhận thay đổi trạng thái lịch hẹn. Tin đăng vẫn giữ nguyên.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await AccountStore.instance.recordAppointment(
          appointment,
          status: status,
        );
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Chưa cập nhật được lịch hẹn. Hãy thử lại.'),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AccountStore.instance,
    builder: (context, _) => AccountPage(
      title: 'Chi tiết lịch hẹn',
      children: [
        InfoCard(
          icon: appointment.status == 'completed'
              ? Icons.check_circle_outline
              : Icons.event_available_outlined,
          title: appointment.statusLabel,
          text: 'Lịch hẹn · #${appointment.id}',
          color: appointment.status == 'cancelled'
              ? context.palette.onSurfaceVariant
              : context.positive,
        ),
        _ProductSummary(
          title: appointment.title,
          price: appointment.price,
          image: appointment.image,
        ),
        _InfoLine('Người bán', appointment.seller),
        _InfoLine('Hình thức', appointment.mode),
        _InfoLine('Điểm hẹn', appointment.location),
        _InfoLine('Thời gian', appointment.when),
        _InfoLine('Thanh toán dự kiến', appointment.payment),
        if (appointment.status == 'scheduled') ...[
          FilledButton(
            onPressed: () => _change(context, 'completed'),
            child: const Text('Đánh dấu hoàn tất'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _change(context, 'cancelled'),
            child: const Text('Hủy lịch hẹn'),
          ),
        ],
      ],
    ),
  );
}
