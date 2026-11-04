import 'package:reloop_campus/features/account/presentation/settings_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/account/application/account_store.dart';
import 'package:reloop_campus/features/account/presentation/account_screens.dart';
import 'package:reloop_campus/features/account/presentation/appointment_screens.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  test(
    'local profile and appointments survive reload and remain separate per account',
    () async {
      final store = AccountStore();
      await store.load('alice');
      store.name = 'Alice';
      store.privacy['school'] = false;
      store.supportRequests.add({
        'topic': 'Tài khoản',
        'details': 'Yêu cầu thử nghiệm',
        'createdAt': '2026-11-05',
      });
      store.appointments.add(
        DemoAppointment(
          id: '1',
          title: 'Book',
          price: 'Free',
          image: '',
          seller: 'Demo',
          location: 'Library',
          when: 'Tomorrow',
          payment: 'None',
          mode: 'Give',
        ),
      );
      await store.save();
      await store.load('bob');
      expect(store.name, 'Sinh viên ReLoop');
      expect(store.appointments, isEmpty);
      await store.load('alice');
      expect(store.name, 'Alice');
      expect(store.privacy['school'], false);
      expect(store.supportRequests.single['topic'], 'Tài khoản');
      expect(store.appointments.single.title, 'Book');
    },
  );
  testWidgets('personal information validates then updates profile', (
    tester,
  ) async {
    await AccountStore.instance.load('profile-test');
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const PersonalInfoScreen()),
    );
    await tester.enterText(find.byType(TextFormField).first, '');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Lưu thay đổi'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pump();
    expect(find.text('Nhập tên của bạn'), findsOneWidget);
  });
  testWidgets('checkout asks for meeting time before proceeding', (
    tester,
  ) async {
    final listing = MockListingRepository().getAllListings().first;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CheckoutScreen(listing: listing),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Xem lại lịch hẹn'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem lại lịch hẹn'));
    await tester.pump();
    expect(find.text('Hãy chọn thời gian gặp.'), findsOneWidget);
  });
  testWidgets('review saves an appointment and completion updates history', (
    tester,
  ) async {
    await AccountStore.instance.load('appointment-test');
    final listing = MockListingRepository().getAllListings().first;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppointmentReviewScreen(
          listing: listing,
          mode: 'Mua',
          location: 'Thư viện',
          when: '10/11/2026 · 10:00',
          payment: 'Tiền mặt khi gặp',
        ),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Xác nhận lưu lịch hẹn demo'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận lưu lịch hẹn demo'));
    await tester.pumpAndSettle();
    expect(AccountStore.instance.appointments, hasLength(1));
    await tester.tap(find.text('Xem lịch hẹn'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Đánh dấu hoàn tất demo'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đánh dấu hoàn tất demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();
    expect(AccountStore.instance.appointments.single.status, 'completed');
    await AccountStore.instance.load('appointment-test');
    expect(AccountStore.instance.appointments.single.status, 'completed');
  });
  testWidgets('account pages fit a small screen with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final page in <Widget>[
      const PersonalInfoScreen(),
      const NotificationSettingsScreen(),
      const VerificationScreen(),
      const ReviewsScreen(),
      const BadgesScreen(),
      const HelpScreen(),
      const AppointmentHistoryScreen(),
      const NotificationsScreen(),
      const PrivacySettingsScreen(),
      const HelpCenterScreen(),
      const ContactSupportScreen(),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: page,
        ),
      );
      await tester.pump();
      expect(
        tester.takeException(),
        isNull,
        reason: page.runtimeType.toString(),
      );
    }
  });
}
