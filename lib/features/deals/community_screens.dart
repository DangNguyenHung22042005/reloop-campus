part of 'deal_screens.dart';

void _go(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
Widget _load<T>(Stream<T> stream, Widget Function(T) render) =>
    StreamBuilder<T>(
      stream: stream,
      builder: (_, s) {
        if (s.hasError) {
          return const Text(
            'Chưa tải được dữ liệu. Kiểm tra kết nối và mở lại màn hình.',
          );
        }
        if (!s.hasData) return const LoadingSurface(height: 88);
        return render(s.data as T);
      },
    );

class PublicRating extends StatelessWidget {
  const PublicRating(this.uid, {super.key});
  final String uid;
  @override
  Widget build(BuildContext context) => _load(
    Community(uid).scores(),
    (rows) => _Tile(
      averageStars(rows.map((r) => r['stars'] as int)),
      'Từ các giao dịch đã hoàn tất',
      icon: Icons.star_outline,
      color: AppColors.mint,
    ),
  );
}

class _FeedbackActions extends StatelessWidget {
  const _FeedbackActions({required this.repo, required this.deal});
  final DealRepository repo;
  final Deal deal;
  @override
  Widget build(BuildContext context) {
    final api = repo.community;

    return Column(
      children: [
        if (deal.state.success)
          _load(api.reviews(sent: true), (rows) {
            final found = rows.where((r) => r['deal'] == deal.id).firstOrNull;
            return found == null
                ? _Tile(
                    'Đánh giá người giao dịch',
                    'Bạn có thể gửi một lần.',
                    color: AppColors.lime,
                    icon: Icons.star_outline,
                    tap: () =>
                        _go(context, FeedbackForm(deal: deal, repo: repo)),
                  )
                : _Tile(
                    'Bạn đã đánh giá ${found['stars']}/5',
                    found['note'],
                    color: AppColors.mint,
                    icon: Icons.star_outline,
                  );
          }),
        _Tile(
          'Báo sự cố giao dịch',
          'Gửi riêng cho đội hỗ trợ',
          icon: Icons.warning_amber,
          color: AppColors.peach,
          tap: () =>
              _go(context, FeedbackForm(deal: deal, repo: repo, issue: true)),
        ),
        TextButton(
          onPressed: () => _go(context, TicketHistory(api, deal: deal.id)),
          child: const Text('Theo dõi xử lý'),
        ),
      ],
    );
  }
}

class FeedbackForm extends StatefulWidget {
  const FeedbackForm({
    super.key,
    required this.deal,
    required this.repo,
    this.issue = false,
  });
  final Deal deal;
  final DealRepository repo;
  final bool issue;
  @override
  State<FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<FeedbackForm> {
  final note = TextEditingController();
  bool busy = false;
  int? choice;
  late final api = widget.repo.community;
  late final ticket = api.ticketId();
  static const labels = [
    'Hẹn đúng giờ',
    'Phản hồi khá nhanh',
    'Khó thống nhất giờ',
    'Trải nghiệm chưa tốt',
    'Rất không hài lòng',
  ];
  static const problems = {
    'misleading': 'Món đồ không đúng mô tả',
    'missedMeeting': 'Không đến điểm hẹn',
    'unsafeBehavior': 'Hành vi không an toàn',
    'other': 'Sự cố khác',
  };
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || choice == null) return;
    setState(() => busy = true);
    try {
      if (widget.issue) {
        await api.submit(
          ticket,
          note.text.trim(),
          deal: widget.deal.id,
          reason: problems.keys.elementAt(choice!),
        );
      } else {
        await api.review(
          widget.deal,
          5 - choice!,
          note.text.trim().isEmpty ? labels[choice!] : note.text,
        );
      }
      if (!mounted) return;
      if (widget.issue) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => TicketHistory(api, deal: widget.deal.id),
          ),
        );
      } else {
        Navigator.pop(context);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Đã lưu đánh giá.')));
      }
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Chưa xác nhận được. Hãy mở lại lịch sử trước khi thử lại.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = widget.issue, d = widget.deal;
    final options = issue
        ? problems.values.toList()
        : [for (int i = 0; i < 5; i++) '${5 - i}/5 · ${labels[i]}'];
    return _Page(
      issue ? 'Báo sự cố giao dịch' : 'Đánh giá người giao dịch',
      [
        Text(
          issue ? 'Gửi riêng cho đội hỗ trợ về “${d.title}”.' : 'Điểm sao công khai. Chỉ hai bên đọc được lời nhận xét. Sau khi gửi, bạn không thể sửa.',
        ),
        const SizedBox(height: 12),
        if (!issue)
          _Partner(
            repo: widget.repo,
            uid: d.buyer == api.uid ? d.seller : d.buyer,
            role: d.title,
          ),
        _Tile(
          issue ? 'Lý do đang chọn' : 'Đang chọn',
          choice == null ? 'Chưa chọn' : options[choice!],
          color: issue ? AppColors.lavender : AppColors.lime,
        ),
        for (int i = 0; i < options.length; i++)
          _Tile(
            options[i],
            '',
            icon: issue
                ? (i == 1 ? Icons.calendar_month : Icons.warning_amber)
                : Icons.star_outline,
            color: i == choice
                ? AppColors.lime
                : [
                    issue ? AppColors.peach : AppColors.mint,
                    AppColors.lavender,
                    AppColors.cream,
                  ][i % 3],
            tap: busy ? null : () => setState(() => choice = i),
          ),
        TextField(
          controller: note,
          enabled: !busy,
          maxLength: 500,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: issue ? 'Ghi chú sự cố' : 'Nhận xét riêng',
            filled: true,
            fillColor: context.panel(AppColors.mint),
          ),
        ),
      ],
      section: issue ? 'RELOOP / HỖ TRỢ' : 'RELOOP / HẬU GIAO DỊCH',
      actions: [
        _action(
          'Hủy',
          'back1',
          busy ? null : () => Navigator.pop(context),
          cream: true,
        ),
        _action(
          busy
              ? 'Đang gửi…'
              : issue
              ? 'Gửi sự cố'
              : 'Lưu đánh giá',
          issue ? 'right' : 'save',
          choice == null || busy ? null : submit,
        ),
      ],
    );
  }
}

Widget _action(
  String label,
  String icon,
  VoidCallback? tap, {
  bool cream = false,
}) => FilledButton(
  onPressed: tap,
  style: FilledButton.styleFrom(
    backgroundColor: cream ? AppColors.cream : AppColors.lime,
    foregroundColor: AppColors.forest,
    minimumSize: const Size(0, 52),
    padding: const EdgeInsets.symmetric(horizontal: 8),
  ),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _glyph(icon),
      const SizedBox(width: 5),
      Flexible(child: Text(label, textAlign: TextAlign.center)),
    ],
  ),
);

class TicketHistory extends StatelessWidget {
  const TicketHistory(this.api, {super.key, this.deal});
  final Community api;
  final String? deal;
  @override
  Widget build(BuildContext context) => _Page('Theo dõi xử lý', [
    _load(api.tickets(), (data) {
      final rows = data.where((r) => deal == null || r['targetId'] == deal);
      if (rows.isEmpty) return const Text('Chưa có yêu cầu hỗ trợ.');
      const states = {
        'pending': 'Chờ xử lý',
        'reviewing': 'Đang xem',
        'resolved': 'Đã xử lý',
        'dismissed': 'Bác bỏ',
      };
      return Column(
        children: [
          for (final r in rows)
            _Tile(
              '${states[r['status']]} · ${dateLabel((r['createdAt'] as Timestamp).toDate())}',
              [
                if (r['targetType'] == 'deal')
                  _FeedbackFormState.problems[r['reason']] ?? 'Sự cố giao dịch',
                r['details'],
              ].join('\n'),
              color: r['status'] == 'resolved'
                  ? AppColors.mint
                  : AppColors.lavender,
            ),
        ],
      );
    }),
  ], section: 'RELOOP / HỖ TRỢ');
}

class ReviewInbox extends StatelessWidget {
  const ReviewInbox(this.repo, {super.key});
  final DealRepository repo;
  @override
  Widget build(BuildContext context) {
    final api = repo.community;
    return _Page('Đánh giá của tôi', [
      _load(
        api.scores(),
        (scores) => _Tile(
          averageStars(scores.map((r) => r['stars'] as int)),
          'Từ các giao dịch đã hoàn tất',
          icon: Icons.star_outline,
          color: AppColors.mint,
        ),
      ),
      _load(repo.inbox(), (all) {
        final deals = Impact(all).items;
        if (deals.isEmpty) {
          return const Text('Bạn chưa có giao dịch đủ điều kiện đánh giá.');
        }
        return Column(
          children: [
            for (final sent in [false, true])
              _load(api.reviews(sent: sent), (rows) {
                final byDeal = {for (final row in rows) row['deal']: row};
                final visible = deals.where(
                  (d) => sent || byDeal.containsKey(d.id),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        sent ? 'Đã gửi và chưa đánh giá' : 'Đã nhận',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (visible.isEmpty) const Text('Chưa nhận đánh giá nào.'),
                    for (final d in visible)
                      _Tile(
                        d.title,
                        byDeal[d.id] == null
                            ? 'Đánh giá ngay'
                            : '${byDeal[d.id]!['stars']}/5 · ${byDeal[d.id]!['note']}',
                        image: d.data['image'],
                        color: byDeal[d.id] == null
                            ? AppColors.lime
                            : AppColors.lavender,
                        tap: () => byDeal[d.id] == null
                            ? _go(context, FeedbackForm(deal: d, repo: repo))
                            : openDeal(context, repo, d.id),
                      ),
                  ],
                );
              }),
          ],
        );
      }),
    ]);
  }
}

class GreenJourney extends StatefulWidget {
  const GreenJourney(
    this.repo, {
    super.key,
    this.threshold,
    this.monthly = false,
  });
  final DealRepository repo;
  final int? threshold;
  final bool monthly;
  @override
  State<GreenJourney> createState() => _GreenJourneyState();
}

class _GreenJourneyState extends State<GreenJourney> {
  late final stream = widget.repo.inbox();
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  void shift(int delta) =>
      setState(() => month = DateTime(month.year, month.month + delta));
  @override
  Widget build(BuildContext context) {
    final repo = widget.repo, goal = widget.threshold, monthly = widget.monthly;
    return _Page(
      monthly
          ? 'Báo cáo tháng'
          : goal == null
          ? 'Góc sống xanh'
          : 'Chi tiết huy hiệu',
      [
        _load(stream, (rows) {
          final impact = Impact(rows), count = impact.items.length;
          final green = GreenProgress(repo.uid, rows);
          final today = DateTime.now();
          final weeks = impact.weeks(month),
              current = impact.month(month).items;
          final before = impact
              .month(DateTime(month.year, month.month - 1))
              .items
              .length;
          final next = Impact.badges.keys.where((k) => k > count).firstOrNull;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (monthly) ...[
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Tháng trước',
                      onPressed: () => shift(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        'Tháng ${month.month}/${month.year}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tháng sau',
                      onPressed:
                          DateTime(
                            month.year,
                            month.month + 1,
                          ).isAfter(DateTime.now())
                          ? null
                          : () => shift(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                _hero(
                  'THÁNG ${month.month}',
                  '${current.length} món dùng lại',
                  'Tháng trước có $before món. Tháng này tích lũy ${green.monthPoints(month)} điểm xanh.',
                  'graph',
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.panel(AppColors.mint),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SỐ MÓN THEO TUẦN',
                        style: V2Typography.eyebrow.copyWith(
                          color: context.palette.onSurface,
                        ),
                      ),
                      for (int i = 0; i < weeks.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Row(
                            children: [
                              Text('Tuần ${i + 1}   '),
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: current.isEmpty
                                      ? 0
                                      : weeks[i] / current.length,
                                  minHeight: 12,
                                  borderRadius: BorderRadius.circular(10),
                                  backgroundColor: context.palette.surface,
                                  color: context.palette.primary,
                                ),
                              ),
                              Text('   ${weeks[i]}'),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (current.isEmpty)
                  const Text('Tháng này chưa có giao dịch hoàn tất.'),
                for (final d in current)
                  _Tile(
                    d.title,
                    "${dateLabel(d.date('at')!)} · +${GreenProgress.award(repo.uid, d)} điểm",
                    image: d.data['image'],
                    tap: () => openDeal(context, repo, d.id),
                  ),
              ] else if (goal != null) ...[
                _hero(
                  count >= goal ? 'HUY HIỆU ĐÃ MỞ KHÓA' : 'ĐANG TÍCH LŨY',
                  Impact.badges[goal]!,
                  count >= goal
                      ? 'Bạn đã góp phần đưa đồ cũ trở lại vòng sử dụng.'
                      : 'Còn ${goal - count} món để mở khóa.',
                  'badge',
                ),
                _Tile(
                  'Tiêu chí',
                  '${count.clamp(0, goal)}/$goal món được dùng lại qua giao dịch hoàn tất.',
                  icon: Icons.done,
                  color: AppColors.mint,
                ),
                if (next != null)
                  _Tile(
                    'Mốc tiếp theo · ${Impact.badges[next]}',
                    'Còn ${next - count} lượt.',
                    color: AppColors.lavender,
                    icon: Icons.schedule,
                  ),
                _Tile(
                  'Xem lịch sử giao dịch',
                  '',
                  icon: Icons.menu_book,
                  tap: () => _go(context, DealHistory(repo: repo)),
                ),
              ] else ...[
                _GreenCard(green),
                _Tile(
                  'Bảng xếp hạng',
                  'Tự nguyện · Có thể ẩn danh',
                  color: AppColors.lavender,
                  icon: Icons.workspace_premium,
                  tap: () => _go(
                    context,
                    GreenRanking(GreenBoard(repo.uid, repo.db), repo),
                  ),
                ),
                _Tile(
                  'Chia sẻ hành trình',
                  'Tạo poster không kèm thông tin cá nhân',
                  color: AppColors.mint,
                  icon: Icons.eco,
                  tap: () => _go(context, GreenPoster(green, count)),
                ),
                _Challenge(
                  today,
                  green.monthPoints(today),
                  impact.month(today).items.length,
                ),
                _hero(
                  'TÁC ĐỘNG CỦA BẠN',
                  '$count món dùng lại',
                  '${impact.items.where((d) => d.seller == repo.uid).length} món trao đi · ${impact.items.where((d) => d.buyer == repo.uid).length} món nhận về',
                  'leaf',
                ),
                _Tile(
                  'Báo cáo tháng',
                  'Xem số món theo tuần',
                  color: AppColors.lime,
                  icon: Icons.calendar_month,
                  tap: () => _go(context, GreenJourney(repo, monthly: true)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'HUY HIỆU BỀN VỮNG',
                    style: V2Typography.eyebrow.copyWith(
                      color: context.palette.primary,
                    ),
                  ),
                ),
                for (final b in Impact.badges.entries)
                  _Tile(
                    b.value,
                    count >= b.key
                        ? 'Đã mở khóa · ${b.key} món'
                        : '$count/${b.key} món',
                    color: count >= b.key ? AppColors.mint : AppColors.cream,
                    icon: Icons.workspace_premium,
                    tap: () =>
                        _go(context, GreenJourney(repo, threshold: b.key)),
                  ),
              ],
              _Tile(
                'Cách tính tác động',
                '',
                color: AppColors.lavender,
                icon: Icons.menu_book,
                tap: () => showDialog<void>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Cách tính tác động'),
                    content: const Text(
                      'Mỗi giao dịch hoàn tất tính một lượt dùng lại cho mỗi bên. Với món mượn, tính khi chủ món xác nhận nhận lại. Các lần mượn riêng biệt có thể dùng cùng một món. Không tính lịch demo hay giao dịch hủy. Tuần bắt đầu từ ngày 1, 8, 15, 22 và 29 theo giờ thiết bị.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: const Text('Đã hiểu'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ],
      green: true,
      section: 'RELOOP / SỐNG XANH',
      actions: [
        _action(
          monthly || goal != null ? 'Về Góc sống xanh' : 'Quay lại',
          'back1',
          () => Navigator.pop(context),
          cream: true,
        ),
      ],
    );
  }

  Widget _hero(String label, String title, String body, String icon) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.forest,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: V2Typography.eyebrow.copyWith(color: AppColors.lime),
                  ),
                ),
                _glyph(icon, light: true),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: V2Typography.display.copyWith(
                fontSize: 28,
                color: AppColors.cream,
              ),
            ),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(color: AppColors.paper)),
          ],
        ),
      );
}
