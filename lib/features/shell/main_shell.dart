import '../safety/data/firebase_report_repository.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../home/presentation/home_screen.dart';
import '../listing/presentation/create_listing_screen.dart';
import '../marketplace/application/marketplace_store.dart';
import '../marketplace/data/mock_listing_repository.dart';
import '../messaging/application/messaging_store.dart';
import '../messaging/data/mock_messaging_repository.dart';
import '../messaging/presentation/conversation_list_screen.dart';
import '../profile/presentation/profile_screen.dart';
import '../safety/application/report_store.dart';
import '../search/presentation/search_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  late final MarketplaceStore _marketplaceStore = MarketplaceStore(
    MockListingRepository(),
  );
  late final MessagingStore _messagingStore = MessagingStore(
    MockMessagingRepository(),
  );
  late final ReportStore _reportStore = ReportStore(
    repository: FirebaseReportRepository(),
  );

  late final List<Widget> _pages = [
    HomeScreen(
      store: _marketplaceStore,
      messagingStore: _messagingStore,
      reportStore: _reportStore,
      onSearchTap: () {
        _marketplaceStore.setCategory('Tất cả');
        setState(() => _currentIndex = 1);
      },
    ),
    SearchScreen(
      store: _marketplaceStore,
      messagingStore: _messagingStore,
      reportStore: _reportStore,
    ),
    CreateListingScreen(store: _marketplaceStore),
    ConversationListScreen(
      messagingStore: _messagingStore,
      marketplaceStore: _marketplaceStore,
      reportStore: _reportStore,
    ),
    ProfileScreen(
      store: _marketplaceStore,
      messagingStore: _messagingStore,
      reportStore: _reportStore,
    ),
  ];

  @override
  void dispose() {
    _marketplaceStore.dispose();
    _messagingStore.dispose();
    _reportStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            elevation: 0,
            selectedItemColor: AppColors.blue,
            unselectedItemColor: AppColors.muted,
            selectedFontSize: 9,
            unselectedFontSize: 9,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'Khám phá',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.search_rounded),
                label: 'Tìm kiếm',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.add_rounded),
                activeIcon: Icon(Icons.add_circle_outline_rounded),
                label: 'Tạo tin',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_outline_rounded),
                activeIcon: Icon(Icons.chat_bubble_rounded),
                label: 'Trò chuyện',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: 'Hồ sơ',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
