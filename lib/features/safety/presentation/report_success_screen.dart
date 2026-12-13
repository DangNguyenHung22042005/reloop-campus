import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class ReportSuccessScreen extends StatelessWidget {
  const ReportSuccessScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        child: Column(
          children: [
            const Spacer(),
            const CircleAvatar(
              radius: 62,
              backgroundColor: AppColors.greenSoft,
              child: CircleAvatar(
                radius: 42,
                backgroundColor: AppColors.green,
                child: Icon(Icons.check_rounded, size: 48, color: Colors.white),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Đã gửi báo cáo',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 10),
            const Text(
              'Cảm ơn bạn đã giúp cộng đồng ReLoop an toàn hơn. Báo cáo đã được đưa vào danh sách chờ xem xét.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.blueSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, color: AppColors.blue),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Danh tính người báo cáo luôn được giữ kín.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            FilledButton(onPressed: onDone, child: const Text('Hoàn tất')),
          ],
        ),
      ),
    ),
  );
}
