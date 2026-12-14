part of 'deal_screens.dart';

Widget _receipt(Deal d) => _Page('Biên nhận giao nhận', [
  _Tile(
    d.title,
    d.terms,
    icon: Icons.inventory_2_outlined,
    color: AppColors.mint,
  ),
  _Tile(
    d.data.containsKey('handoffCode') ? 'Đã nhận bằng QR' : 'Đã nhận thủ công',
    dateLabel(d.date('at')!),
    icon: Icons.check_circle_outline,
    color: AppColors.forest,
  ),
  _Tile('Điểm giao nhận', d.data['place'], icon: Icons.location_on_outlined),
  SelectableText('Mã biên nhận · ${d.data['event']}'),
  const SizedBox(height: 16),
  Text(
    d.state == DealState.borrowed
        ? 'Biên nhận này chỉ ghi nhận lúc mượn. Khi trả món, hai bên cần xác nhận riêng.'
        : 'Biên nhận này chỉ xác nhận giao nhận, không xác nhận thanh toán.',
  ),
], green: true);

class HandoffScreen extends StatefulWidget {
  const HandoffScreen(this.repo, this.deal, {super.key, this.scanner});
  final DealRepository repo;
  final Deal deal;
  final Widget Function(ValueChanged<String>)? scanner;
  @override
  State<HandoffScreen> createState() => _HandoffScreenState();
}

class _HandoffScreenState extends State<HandoffScreen> {
  Deal get deal => widget.deal;
  bool get owner => widget.repo.uid == deal.seller;
  late final updates = widget.repo.watch(deal.id);
  HandoffTicket? ticket;
  Timer? clock;
  bool busy = false;
  bool submitted = false;
  String? problem;

  @override
  void initState() {
    super.initState();
    if (owner) load();
  }

  @override
  void dispose() {
    clock?.cancel();
    super.dispose();
  }

  Future<void> load([String? raw]) async {
    if (busy || (!owner && (ticket != null || problem != null))) return;
    clock?.cancel();
    setState(() {
      busy = true;
      problem = null;
      ticket = null;
    });
    try {
      final value = owner
          ? await widget.repo.issueQr(deal)
          : await widget.repo.checkQr(deal, raw!);
      if (!mounted) return;
      ticket = value;
      clock = Timer.periodic(const Duration(seconds: 1), (t) {
        if (seconds <= 0) t.cancel();
        setState(() {});
      });
    } catch (e) {
      problem =
          e is FormatException ||
              (!owner &&
                  e is FirebaseException &&
                  e.code == 'permission-denied')
          ? 'Mã sai hoặc đã được thay thế'
          : 'Không thể kiểm tra mã';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  int get seconds => ticket?.remaining(DateTime.now()).clamp(0, 120) ?? 0;

  Future<void> confirm() async {
    if (busy || submitted || seconds == 0) return;
    setState(() {
      busy = true;
      submitted = true;
    });
    try {
      await widget.repo.act(
        deal,
        deal.mode == ExchangeMode.borrow
            ? DealState.borrowed
            : DealState.completed,
        {'handoffCode': ticket!.code},
      );
      // Only display a receipt after the server-backed stream confirms the write.
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        submitted = false;
        problem = e is FirebaseException && e.code == 'permission-denied'
            ? 'Mã hết hạn hoặc không còn hiệu lực'
            : 'Chưa xác minh được kết quả';
      });
    }
  }

  Widget scan() =>
      widget.scanner?.call(load) ??
      MobileScanner(
        onDetect: (capture) {
          for (final barcode in capture.barcodes) {
            if (barcode.format == BarcodeFormat.qrCode &&
                barcode.rawValue != null) {
              load(barcode.rawValue!);
              break;
            }
          }
        },
        errorBuilder: (_, error) => const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Không mở được camera. Hãy cấp quyền trong Cài đặt hoặc quay lại và chọn “Tôi đã nhận”.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => StreamBuilder<Deal>(
    stream: updates,
    initialData: deal,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const _Page('Mất kết nối giao dịch', [
          Text('Quay lại và mở lại giao dịch để kiểm tra kết quả.'),
        ]);
      }
      final current = snapshot.data!;
      if (current.state != DealState.handed) {
        final received =
            current.state == DealState.completed ||
            current.state == DealState.borrowed;
        final matched =
            ticket != null && current.data['handoffCode'] == ticket!.code;
        return _Page(
          matched && (owner || submitted)
              ? 'Giao nhận thành công'
              : 'Mã không còn hiệu lực',
          [
            _Tile(
              current.title,
              matched
                  ? 'Mã đã dùng · ${current.state.label}'
                  : '${current.state.label} · Không cần xác nhận lại.',
              color: AppColors.mint,
              icon: Icons.check_circle_outline,
            ),
            if (current.state == DealState.borrowed)
              const Text('Khi trả món, hai bên vẫn cần xác nhận trả.'),
            if (received)
              FilledButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => _receipt(current)),
                ),
                child: const Text('Xem biên nhận'),
              ),
          ],
          green: true,
        );
      }
      if (busy) {
        return _Page(submitted ? 'Đang xác nhận' : 'Đang kiểm tra mã', [
          const LinearProgressIndicator(),
          if (submitted)
            const Text('Bạn có thể kiểm tra lại trong Lịch sử giao dịch.'),
        ]);
      }
      if (problem != null || (ticket != null && seconds == 0)) {
        return _Page(problem ?? 'Mã đã hết hạn', [
          _Tile(
            deal.title,
            owner ? 'Tạo mã mới khi người nhận đã sẵn sàng.' : 'Kiểm tra kết nối và quét mã mới của đúng giao dịch. Bạn cũng có thể quay lại để nhận thủ công.',
            icon: Icons.info_outline,
          ),
          FilledButton(
            onPressed: () {
              if (owner) {
                load();
              } else {
                clock?.cancel();
                setState(() {
                  problem = null;
                  ticket = null;
                });
              }
            },
            child: Text(owner ? 'Tạo mã mới' : 'Quét lại'),
          ),
        ]);
      }
      if (ticket == null) {
        return _Page('Quét QR nhận món', [
          _Tile(deal.title, deal.terms, color: AppColors.mint),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(aspectRatio: 1, child: scan()),
          ),
          const SizedBox(height: 16),
          const Text(
            'Đưa mã trên máy chủ món vào khung. Bạn sẽ đối chiếu thông tin trước khi xác nhận.',
          ),
        ]);
      }
      return _Page(owner ? 'Mã giao nhận' : 'Đối chiếu giao nhận', [
        if (owner)
          Center(
            child: QrImageView(
              data: ticket!.payload,
              size: 248,
              padding: const EdgeInsets.all(26),
              backgroundColor: Colors.white,
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(
            'Mã còn hiệu lực $seconds giây',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        _Tile(
          deal.title,
          deal.terms,
          color: AppColors.mint,
          icon: Icons.inventory_2_outlined,
        ),
        _Tile(
          deal.data['place'],
          deal.date('meeting') == null ? '' : dateLabel(deal.date('meeting')!),
          icon: Icons.place_outlined,
        ),
        Text(
          owner
              ? 'Chỉ đưa mã cho người nhận trực tiếp. Mã mới sẽ thay thế mã trước.'
              : 'Chỉ xác nhận khi đã nhận đúng món. QR không chuyển tiền hay xác nhận thanh toán.',
        ),
        const SizedBox(height: 14),
        if (owner)
          OutlinedButton(
            onPressed: () => load(),
            child: const Text('Tạo mã mới'),
          )
        else
          FilledButton(
            onPressed: confirm,
            child: const Text('Xác nhận đã nhận món'),
          ),
      ]);
    },
  );
}
