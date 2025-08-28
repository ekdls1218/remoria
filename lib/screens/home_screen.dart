import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:story_book/screens/matching_screen.dart';
import 'package:story_book/screens/my_matchings_screen.dart';
import 'story_screen.dart';
import 'create_story_screen.dart';
import 'storybook_creation_screen.dart';
import 'profile_screen.dart';
import 'debug_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/matching_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  
  late final List<Widget> _screens;
  final GlobalKey<StoryScreenState> _storyScreenKey = GlobalKey<StoryScreenState>();
  
  @override
  void initState() {
    super.initState();
    _screens = [
      StoryScreen(key: _storyScreenKey),
      // const CreateStoryScreen(),
      const MyMatchingsScreen(),
      const StorybookCreationScreen(),
      const ProfileScreen(),
    ];
    _checkGuideStatus();
  }
  
  void _checkGuideStatus() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isAuthenticated && authProvider.user != null) {
      final matchingProvider = context.read<MatchingProvider>();
      await matchingProvider.checkGuideStatus(authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1), // 그림자 색
              blurRadius: 5,  // 번짐 정도
              spreadRadius: 0,
              offset: const Offset(0, -1), // 위쪽(-y)으로 그림자
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) async{
            if (index == 2) {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  fullscreenDialog: true,                 // iOS식 모달 느낌
                  builder: (_) => const StorybookCreationScreen(),
                ),
              );
              return; // index 바꾸지 않음
            }
            // 홈 탭으로 돌아왔을 때 스토리 다시 로드
            if (index == 0 && _selectedIndex != 0) {
              _storyScreenKey.currentState?.loadStories();
            }
            setState(() {
              _selectedIndex = index;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home),
              selectedIcon: Icon(Icons.home),
              label: '홈',
            ),
            // NavigationDestination(
            //   icon: Icon(Icons.home),
            //   selectedIcon: Icon(Icons.home),
            //   label: '임시',
            // ),
            NavigationDestination(
              icon: Icon(Icons.textsms),
              selectedIcon: Icon(Icons.textsms),
              label: '채팅',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_circle),
              selectedIcon: Icon(Icons.add_circle),
              label: '생성',
            ),
            NavigationDestination(
              icon: Icon(Icons.person),
              selectedIcon: Icon(Icons.person),
              label: 'MY',
            ),
          ],
        ),
      )
    );
  }

  PreferredSizeWidget? _buildAppBar() {
    switch(_selectedIndex) {
      case 0:
        return AppBar(
          title: const Text(
            'Remoria',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 36,
            ),
          ),
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.bug_report, color: Colors.black54),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const DebugScreen()),
                );
              },
            ),
          ],
        );
      case 1:
        return AppBar(
          title: const Text(
            '내 채팅',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 24,
              color: Color(0xFF4A4A4A),
            ),
          ),
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_none, color: Color(0xFF4A4A4A)),
              onPressed: () {},
            ),
          ],
        );
      case 3:
        return AppBar(
          title: const Text(
            '마이 페이지',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 24,
              color: Color(0xFF4A4A4A),
            ),
          ),
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_none, color: Color(0xFF4A4A4A)),
              onPressed: () {},
            ),
          ],
          backgroundColor: Color(0xFFF5F5F5),
        );


    }
  }

}
