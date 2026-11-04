import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ui_helpers.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  static const _items = [
    (
      'MC',
      'Maya Chen',
      'Đèn bàn LED',
      'Mình gặp ở thư viện nhé?',
      '2 phút',
      2,
      true,
    ),
    (
      'TA',
      'Tuấn Anh',
      'Bộ giáo trình UX',
      'Cảm ơn bạn nhiều!',
      '1 giờ',
      0,
      false,
    ),
    ('HN', 'Hà Nguyên', 'Ghế học', 'Bạn muốn đổi món gì?', 'Hôm qua', 0, false),
    (
      'ML',
      'Minh Long',
      'Xe đạp mini',
      'Mình đã gửi đề nghị.',
      'Thứ 2',
      0,
      false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
            child: Row(
              children: [
                Text(
                  'Trò chuyện',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => DemoNotice.show(context),
                  icon: const Icon(Icons.search_rounded, color: AppColors.navy),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const Padding(
                padding: EdgeInsets.only(left: 68),
                child: Divider(height: 1),
              ),
              itemBuilder: (context, index) {
                final item = _items[index];
                return InkWell(
                  onTap: () => DemoNotice.show(
                    context,
                    'Chat chi tiết sẽ được bổ sung ở milestone tiếp theo',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: item.$7
                              ? AppColors.blueSoft
                              : AppColors.greenSoft,
                          child: Text(
                            item.$1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: item.$7 ? AppColors.blue : AppColors.green,
                            ),
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.$2,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                item.$3,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.blue,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                item.$4,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              item.$5,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.muted,
                              ),
                            ),
                            if (item.$6 > 0) ...[
                              const SizedBox(height: 18),
                              Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: AppColors.blue,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${item.$6}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
