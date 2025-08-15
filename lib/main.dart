import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'providers/auth_provider.dart';
import 'providers/story_provider.dart';
import 'providers/region_provider.dart';
import 'providers/matching_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/guide_apply_screen.dart';
import 'screens/bookmarks/bookmarks_screen.dart';
import 'screens/my_stories_screen.dart';
import 'screens/region_stories_screen.dart';
import 'screens/comments_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 한국어 로케일 초기화
  await initializeDateFormatting('ko_KR', null);
  
  // 카카오 SDK 초기화
  KakaoSdk.init(nativeAppKey: '7da0aa204b3831b16366d23fc69932bf');
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => StoryProvider()),
        ChangeNotifierProvider(create: (_) => RegionProvider()),
        ChangeNotifierProvider(create: (_) => MatchingProvider()),
      ],
      child: MaterialApp(
        title: 'Story Book',
        debugShowCheckedModeBanner: false, // DEBUG 배너 제거
        theme: ThemeData(
          fontFamily: 'SUIT',
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFEDE8D0),
            brightness: Brightness.light,
          ),
          primaryColor: const Color(0xFFEDE8D0),
          scaffoldBackgroundColor: Colors.grey[50],
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFEDE8D0),
            foregroundColor: Colors.black87,
            elevation: 0,
            centerTitle: true,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEDE8D0),
              foregroundColor: Colors.black87,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          cardTheme: CardThemeData(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          bottomNavigationBarTheme: const BottomNavigationBarThemeData(
            backgroundColor: Colors.white,
            selectedItemColor: Color(0xFFB8B299),
            unselectedItemColor: Colors.grey,
          ),
          useMaterial3: true,
        ),
        initialRoute: '/',
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/':
              return MaterialPageRoute(builder: (_) => const SplashScreen());
            case '/login':
              return MaterialPageRoute(builder: (_) => const LoginScreen());
            case '/home':
              return MaterialPageRoute(builder: (_) => const HomeScreen());
            case '/guide-apply':
              return MaterialPageRoute(builder: (_) => const GuideApplyScreen());
            case '/bookmarks':
              return MaterialPageRoute(builder: (_) => const BookmarksScreen());
            case '/my-stories':
              return MaterialPageRoute(builder: (_) => const MyStoriesScreen());
            case '/region-stories':
              final String regionCategory = settings.arguments as String;
              return MaterialPageRoute(
                builder: (_) => RegionStoriesScreen(regionCategory: regionCategory),
              );
            case '/comments':
              final String storyId = settings.arguments as String;
              return MaterialPageRoute(
                builder: (_) => CommentsScreen(storyId: storyId),
              );
            default:
              return MaterialPageRoute(builder: (_) => const SplashScreen());
          }
        },
      ),
    );
  }
}
