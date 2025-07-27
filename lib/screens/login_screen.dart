import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../providers/auth_provider.dart';
import '../constants/api_constants.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFEDE8D0),
              Color(0xFFE5DFC7),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 앱 로고 또는 타이틀
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.book,
                      size: 80,
                      color: Color(0xFF8B7355),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Story Book',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF5D4E37),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '당신의 여행 이야기를 공유하세요',
                    style: TextStyle(
                      fontSize: 16,
                      color: Color(0xFF7D6F5D),
                    ),
                  ),
                  const SizedBox(height: 48),
                  
                  // 카카오 로그인 버튼
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, child) {
                      if (authProvider.isLoading) {
                        return const CircularProgressIndicator(
                          color: Colors.white,
                        );
                      }
                      
                      return ElevatedButton(
                        onPressed: () async {
                        // 서버 연결 테스트
                        try {
                        debugPrint('서버 연결 테스트 중...');
                          final response = await http.get(
                          Uri.parse('${ApiConstants.baseUrl.replaceAll('/api/v1', '')}/health'),
                        );
                        debugPrint('서버 상태: ${response.statusCode}');
                        } catch (e) {
                        debugPrint('서버 연결 실패: $e');
                        }
                        
                          final success = await authProvider.loginWithKakao();
                          if (success && context.mounted) {
                            Navigator.pushReplacementNamed(context, '/home');
                          } else if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('로그인에 실패했습니다. 다시 시도해주세요.'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFEE500),
                          foregroundColor: Colors.black87,
                          minimumSize: const Size(double.infinity, 56),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.network(
                              'https://developers.kakao.com/assets/img/about/logos/kakaolink/kakaolink_btn_small.png',
                              height: 24,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(Icons.chat_bubble, size: 24);
                              },
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '카카오 로그인',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
