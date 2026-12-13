import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/messaging/application/messaging_store.dart';
import 'package:reloop_campus/features/safety/application/report_store.dart';
import 'package:reloop_campus/features/account/presentation/settings_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/account/application/account_store.dart';
import 'package:reloop_campus/features/account/domain/account_profile.dart';
import 'package:reloop_campus/features/account/domain/account_profile_repository.dart';
import 'package:reloop_campus/features/account/presentation/account_screens.dart';
import 'package:reloop_campus/features/account/presentation/appointment_screens.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  test('local profile and appointments survive reload and remain separate per account', () async {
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
  });
  test('remote profile replaces cache and profile updates sync back', () async {
    final repository = _MemoryProfileRepository(
      const AccountProfile(
        displayName: 'Tên trên Firestore',
        university: 'Đại học ReLoop',
        dorm: 'KTX A',
        bio: 'Sống xanh mỗi ngày',
        avatarUrl: 'https://example.com/old-avatar.jpg',
      ),
    );
    final store = AccountStore();

    await store.load('firebase-user', profileRepository: repository);

    expect(store.name, 'Tên trên Firestore');
    expect(store.university, 'Đại học ReLoop');
    expect(store.avatarPath, 'https://example.com/old-avatar.jpg');

    await store.saveProfile(
      name: 'Tên đã cập nhật',
      university: 'Đại học Xanh',
      dorm: 'Thư viện',
      bio: 'Ưu tiên tái sử dụng',
      avatarPath: 'C:/temp/new-avatar.png',
    );

    expect(repository.uploadedPath, 'C:/temp/new-avatar.png');
    expect(repository.saved?.displayName, 'Tên đã cập nhật');
    expect(
      repository.saved?.avatarUrl,
      'https://example.com/uploaded-avatar.png',
    );
    expect(store.avatarPath, 'https://example.com/uploaded-avatar.png');

    final reloaded = AccountStore();
    await reloaded.load('firebase-user', profileRepository: repository);
    expect(reloaded.name, 'Tên đã cập nhật');
    expect(reloaded.avatarPath, 'https://example.com/uploaded-avatar.png');
  });
  test('new Firebase user receives a complete default profile', () async {
    final repository = _MemoryProfileRepository(null);
    final store = AccountStore();

    await store.load('new-firebase-user', profileRepository: repository);

    expect(repository.saved, isNotNull);
    expect(repository.saved!.displayName, 'Sinh viên ReLoop');
    expect(repository.saved!.university, isEmpty);
    expect(repository.saved!.avatarUrl, isEmpty);
  });
  test(
    'missing cloud profile never blocks login and retries on save',
    () async {
      final repository = _RecoveringProfileRepository();
      final store = AccountStore();

      await store.load('deleted-profile-user', profileRepository: repository);

      expect(store.name, 'Sinh viên ReLoop');
      expect(store.hasProfileSyncError, isTrue);

      repository.online = true;
      await store.saveProfile(
        name: 'Tài khoản đã khôi phục',
        university: '',
        dorm: '',
        bio: '',
        avatarPath: '',
      );

      expect(store.hasProfileSyncError, isFalse);
      expect(repository.saved?.displayName, 'Tài khoản đã khôi phục');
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
      find.text('Xác nhận lưu lịch hẹn'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận lưu lịch hẹn'));
    await tester.pumpAndSettle();
    expect(AccountStore.instance.appointments, hasLength(1));
    await tester.tap(find.text('Xem lịch hẹn'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Đánh dấu hoàn tất'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đánh dấu hoàn tất'));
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
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      for (final page in <Widget>[
        const PersonalInfoScreen(),
        const NotificationSettingsScreen(),
        const VerificationScreen(),
        const ReviewsScreen(),
        const BadgesScreen(),
        const HelpScreen(),
        const AppointmentHistoryScreen(),
        NotificationsScreen(
          chat: MessagingStore.empty('viewer'),
          market: MarketplaceStore(
            null,
            seller: () => MockListingRepository.linh,
          ),
          reports: ReportStore(),
        ),
        const PrivacySettingsScreen(),
        const HelpCenterScreen(),
        const ContactSupportScreen(),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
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
    }
  });
}

class _MemoryProfileRepository implements AccountProfileRepository {
  _MemoryProfileRepository(this.saved);

  AccountProfile? saved;
  String? uploadedPath;

  @override
  Future<AccountProfile?> load(String uid) async => saved;

  @override
  Future<void> save(String uid, AccountProfile profile) async {
    saved = profile;
  }

  @override
  Future<String> uploadAvatar(String uid, String localPath) async {
    uploadedPath = localPath;
    return 'https://example.com/uploaded-avatar.png';
  }
}

class _RecoveringProfileRepository implements AccountProfileRepository {
  bool online = false;
  AccountProfile? saved;

  @override
  Future<AccountProfile?> load(String uid) async => null;

  @override
  Future<void> save(String uid, AccountProfile profile) async {
    if (!online) throw StateError('permission-denied');
    saved = profile;
  }

  @override
  Future<String> uploadAvatar(String uid, String localPath) async => localPath;
}
