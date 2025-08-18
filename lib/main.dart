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
          colorScheme: const ColorScheme.light(
            primary: Color(0xFFFE7B29),   // 메인 색상
            secondary: Color(0xFFFAD75E), // 보조 색상
            background: Colors.white
          ),
          scaffoldBackgroundColor: Colors.white,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFFFE7B29),
            elevation: 0,
            surfaceTintColor: Colors.transparent,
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
          navigationBarTheme: NavigationBarThemeData(
            height: 70,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            indicatorColor: Colors.transparent,
            iconTheme: MaterialStateProperty.resolveWith((states) {
              final selected = states.contains(MaterialState.selected);
              return IconThemeData(
                color: selected ? const Color(0xFFFE7B29) : const Color(0xFFB3B3B3),
                size: 30,
              );
            }),
            labelTextStyle: MaterialStateProperty.resolveWith((states) {
              final selected = states.contains(MaterialState.selected);
              return TextStyle(
                color: selected ? const Color(0xFFFE7B29) : const Color(0xFFB3B3B3),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              );
            }),
          ),
          // 전역 스플래쉬 설정
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          hoverColor: Colors.transparent,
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
