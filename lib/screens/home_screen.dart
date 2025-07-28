import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
      const CreateStoryScreen(),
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
      appBar: AppBar(
        title: const Text(
          'STORY BOOK',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            letterSpacing: 1.2,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFFEDE8D0),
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
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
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
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '홈(숏츠)',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: '생성',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories),
            label: '생성2',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '마이',
          ),
        ],
      ),
    );
  }
}
