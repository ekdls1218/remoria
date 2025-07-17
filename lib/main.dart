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
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/home': (context) => const HomeScreen(),
          '/guide-apply': (context) => const GuideApplyScreen(),
          '/bookmarks': (context) => const BookmarksScreen(),
          '/my-stories': (context) => const MyStoriesScreen(),
        },
      ),
    );
  }
}
