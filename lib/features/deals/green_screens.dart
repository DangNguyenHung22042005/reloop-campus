part of 'deal_screens.dart';

class _GreenCard extends StatelessWidget {
  const _GreenCard(this.green);
  final GreenProgress green;
  @override
  Widget build(BuildContext context) {
    final next = green.next;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.spa_rounded, color: AppColors.lime, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  green.level,
                  style: V2Typography.eyebrow.copyWith(color: AppColors.lime),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${green.points} điểm xanh',
            style: V2Typography.display.copyWith(
              color: AppColors.paper,
              fontSize: 30,
            ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: green.progress,
            color: AppColors.lime,
            backgroundColor: AppColors.green,
            minHeight: 10,
            borderRadius: BorderRadius.circular(12),
          ),
          const SizedBox(height: 10),
          Text(
            next == null
                ? 'Bạn đã đạt cấp cao nhất!'
                : 'Còn ${next - green.points} điểm để lên cấp ${GreenProgress.levels[next]}',
            style: const TextStyle(color: AppColors.mint),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.lime),
              onPressed: () => _go(
                context,
                _Page('Điểm và cấp độ', [
                  const _Tile(
                    'Mua hoặc bán',
                    'Mỗi bên +10 điểm khi đã giao nhận.',
                    color: AppColors.mint,
                  ),
                  const _Tile(
                    'Trao đổi',
                    'Mỗi bên +15 điểm khi đã trao đổi.',
                    color: AppColors.lavender,
                  ),
                  const _Tile(
                    'Tặng',
                    'Người tặng +25 điểm. Người nhận +0 điểm.',
                    color: AppColors.cream,
                  ),
                  const _Tile(
                    'Cho mượn',
                    'Chủ món +15 điểm khi xác nhận đã nhận lại. Người mượn +0 điểm.',
                    color: AppColors.mint,
                  ),
                  const Text(
                    'Mỗi giao dịch đủ điều kiện tính một lần, kể cả giao dịch cũ. Cả hai bên đều có một lượt dùng lại.',
                  ),
                  const SizedBox(height: 16),
                  for (final e in GreenProgress.levels.entries)
                    _Tile(
                      e.value,
                      'Từ ${e.key} điểm',
                      color: e.key == green.floor
                          ? AppColors.lime
                          : AppColors.cream,
                      icon: e.key <= green.points ? Icons.done : Icons.schedule,
                    ),
                ], green: true),
              ),
              child: const Text('Xem cách tính điểm →'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Challenge extends StatelessWidget {
  const _Challenge(this.date, this.points, this.count);
  final DateTime date;
  final int points, count;
  @override
  Widget build(BuildContext context) {
    Widget goal(String label, int value, int target) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${value >= target ? "✓ " : ""}$label · $value/$target',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: (value / target).clamp(0, 1),
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
            color: context.palette.primary,
            backgroundColor: context.palette.surface,
          ),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.panel(AppColors.peach),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Thử thách tháng ${date.month}/${date.year}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          goal('Lượt dùng lại', count, 3),
          goal('Điểm xanh', points, 30),
          const SizedBox(height: 12),
          Text(
            count >= 3 && points >= 30
                ? 'Bạn đã hoàn thành cả hai thử thách!'
                : 'Mục tiêu làm mới đầu tháng, không cộng điểm thưởng.',
          ),
        ],
      ),
    );
  }
}

class GreenRanking extends StatefulWidget {
  const GreenRanking(this.api, this.repo, {super.key});
  final GreenBoard api;
  final DealRepository repo;
  @override
  State<GreenRanking> createState() => GreenRankingState();
}

class GreenRankingState extends State<GreenRanking> {
  late var settings = widget.api.settings();
  late var leaders = widget.api.leaders();
  bool busy = false;
  String? error;
  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await task();
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Chưa đồng bộ được. Kiểm tra kết nối và thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> sync() async {
    final rows = await widget.repo.inbox().first.timeout(
      const Duration(seconds: 12),
    );
    await widget.api.reconcile(GreenProgress(widget.repo.uid, rows));
  }

  Future<void> named() async {
    var input = '';
    final label = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Chọn biệt danh'),
        scrollable: true,
        content: TextField(
          onChanged: (value) => input = value,
          maxLength: 24,
          decoration: const InputDecoration(
            hintText: 'Ví dụ: Lá tháng ba',
            helperText: 'Biệt danh sẽ hiện cùng tổng điểm.',
            helperMaxLines: 3,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              if (input.trim().isNotEmpty) {
                Navigator.pop(c, input.trim());
              }
            },
            child: const Text('Công khai biệt danh'),
          ),
        ],
      ),
    );
    if (mounted && label != null) {
      await run(() => widget.api.participate(label));
    }
  }

  @override
  Widget build(BuildContext context) => _Page('Bảng xếp hạng', [
    const Text(
      'Xếp theo tổng điểm từ trước đến nay. Người dùng ReLoop đã đăng nhập có thể xem điểm và biệt danh bạn chọn. Rút tham gia sẽ gỡ tên và giữ nguyên điểm riêng.',
    ),
    const SizedBox(height: 14),
    if (busy) const LinearProgressIndicator(),
    if (error != null) Text(error!),
    StreamBuilder<Fields>(
      stream: settings,
      builder: (context, s) {
        if (s.hasError) {
          return TextButton(
            onPressed: () => setState(() => settings = widget.api.settings()),
            child: const Text('Thử tải lại tùy chọn'),
          );
        }
        if (!s.hasData) return const LoadingSurface();
        final data = s.data!, key = data['entry'], label = data['label'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Tile(
              key == ''
                  ? 'Bạn chưa tham gia'
                  : label == ''
                  ? 'Bạn đang ẩn danh'
                  : 'Biệt danh · $label',
              '${data["points"]} điểm đã đồng bộ',
              icon: Icons.shield_outlined,
              color: AppColors.mint,
            ),
            if (key == '' || label != '')
              FilledButton(
                onPressed: busy
                    ? null
                    : () => run(() => widget.api.participate('')),
                child: Text(
                  key == '' ? 'Tham gia ẩn danh' : 'Chuyển sang ẩn danh',
                ),
              ),
            OutlinedButton(
              onPressed: busy ? null : named,
              child: Text(
                key == '' ? 'Tham gia bằng biệt danh' : 'Đặt biệt danh',
              ),
            ),
            if (key != '')
              TextButton(
                onPressed: busy
                    ? null
                    : () => run(() => widget.api.participate(null)),
                child: const Text('Rút tham gia'),
              ),
            TextButton.icon(
              onPressed: busy ? null : () => run(sync),
              icon: const Icon(Icons.sync),
              label: const Text('Đồng bộ lại điểm'),
            ),
            const SizedBox(height: 10),
            StreamBuilder<List<Fields>>(
              stream: leaders,
              builder: (context, s) {
                if (s.hasError) {
                  return TextButton(
                    onPressed: () =>
                        setState(() => leaders = widget.api.leaders()),
                    child: const Text('Thử tải lại xếp hạng'),
                  );
                }
                if (!s.hasData) return const LoadingSurface();
                final rows = s.data!;
                if (rows.isEmpty) {
                  return const Text('Chưa có ai tham gia bảng xếp hạng.');
                }
                int rank = 0;
                final tiles = <Widget>[];
                for (int i = 0; i < rows.length; i++) {
                  final row = rows[i], mine = key == row['entry'];
                  if (i == 0 || row['points'] != rows[i - 1]['points']) {
                    rank = i + 1;
                  }
                  tiles.add(
                    _Tile(
                      '#$rank  ${row["label"] == "" ? "Ẩn danh" : row["label"]}${mine ? " · Bạn" : ""}',
                      '${row["points"]} điểm xanh',
                      color: mine ? AppColors.lime : AppColors.cream,
                    ),
                  );
                }
                return Column(children: tiles);
              },
            ),
          ],
        );
      },
    ),
  ], green: true);
}

class GreenPoster extends StatefulWidget {
  const GreenPoster(this.green, this.count, {super.key});
  final GreenProgress green;
  final int count;
  @override
  State<GreenPoster> createState() => _GreenPosterState();
}

class _GreenPosterState extends State<GreenPoster> {
  bool sharing = false;
  late final art = _PosterArt(
    widget.green.level,
    widget.green.points,
    widget.count,
  );
  Future<void> share(BuildContext origin) async {
    if (sharing) return;
    final box = origin.findRenderObject() as RenderBox;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    setState(() => sharing = true);
    try {
      final recorder = ui.PictureRecorder();
      art.paint(Canvas(recorder), const Size(1080, 1350));
      final picture = recorder.endRecording();
      final image = await picture.toImage(1080, 1350);
      picture.dispose();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (!mounted) return;
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(bytes!.buffer.asUint8List(), mimeType: 'image/png'),
          ],
          fileNameOverrides: ['reloop-campus.png'],
          sharePositionOrigin: anchor,
        ),
      );
      if (result.status == ShareResultStatus.unavailable) {
        throw StateError('share');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không mở được bảng chia sẻ. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => _Page(
    'Poster của bạn',
    [
      ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: 4 / 5,
          child: CustomPaint(painter: art),
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'Ảnh chỉ gồm cấp độ, điểm và lượt dùng lại. Bạn chọn nơi gửi ở bước tiếp theo.',
      ),
      const SizedBox(height: 12),
    ],
    green: true,
    actions: [
      Builder(
        builder: (c) => FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.lime,
            foregroundColor: AppColors.forest,
          ),
          onPressed: sharing ? null : () => share(c),
          icon: const Icon(Icons.ios_share),
          label: Text(sharing ? 'Đang tạo ảnh…' : 'Chia sẻ poster'),
        ),
      ),
    ],
  );
}

class _PosterArt extends CustomPainter {
  const _PosterArt(this.level, this.points, this.count);
  final String level;
  final int points, count;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1080, size.height / 1350);
    canvas.clipRect(const Rect.fromLTWH(0, 0, 1080, 1350));
    canvas.drawColor(AppColors.forest, BlendMode.src);
    void line(
      String text,
      double x,
      double y,
      double font,
      Color color, {
      double width = 930,
    }) {
      final p = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: font,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(x, y);
      if (p.width > width) canvas.scale(width / p.width);
      p.paint(canvas, Offset.zero);
      canvas.restore();
      p.dispose();
    }

    line('RELOOP  /  CAMPUS', 72, 66, 43, AppColors.lime);
    canvas.drawCircle(
      const Offset(920, 190),
      220,
      Paint()..color = AppColors.coral,
    );
    for (final i in [0, 1, 2]) {
      canvas.save();
      canvas.translate(748, 525);
      canvas.rotate(-1.05 + i * 0.87);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTWH(-94, -342, 188, 342),
          topLeft: const Radius.circular(184),
          bottomRight: const Radius.circular(184),
        ),
        Paint()
          ..color = [AppColors.lavender, AppColors.lime, AppColors.mint][i],
      );
      canvas.restore();
    }
    line('Sống', 70, 212, 135, AppColors.paper);
    line('xanh.', 70, 352, 135, AppColors.paper);
    line(level, 72, 592, 96, AppColors.lime);
    for (int i = 0; i < 2; i++) {
      final x = 70 + i * 480.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 790, 456, 330),
          const Radius.circular(54),
        ),
        Paint()..color = i == 0 ? AppColors.lime : AppColors.lavender,
      );
      line(
        i == 0 ? '$points' : '$count',
        x + 36,
        822,
        142,
        AppColors.forest,
        width: 380,
      );
      line(
        i == 0 ? 'điểm xanh' : 'lượt dùng lại',
        x + 36,
        1010,
        47,
        AppColors.forest,
        width: 380,
      );
    }
    line('Đồ cũ, vòng đời mới.', 72, 1200, 58, AppColors.mint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PosterArt old) =>
      level != old.level || points != old.points || count != old.count;
}
