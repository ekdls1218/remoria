import 'package:flutter/material.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

class KakaoTestScreen extends StatefulWidget {
  const KakaoTestScreen({Key? key}) : super(key: key);

  @override
  State<KakaoTestScreen> createState() => _KakaoTestScreenState();
}

class _KakaoTestScreenState extends State<KakaoTestScreen> {
  String _result = '테스트 준비';

  Future<void> _testKakaoLogin() async {
    setState(() {
      _result = '카카오 로그인 시도 중...';
    });

    try {
      // 카카오톡 설치 여부 확인
      bool isInstalled = await isKakaoTalkInstalled();
      setState(() {
        _result += '\n카카오톡 설치: $isInstalled';
      });

      // 카카오 로그인
      OAuthToken token;
      if (isInstalled) {
        try {
          token = await UserApi.instance.loginWithKakaoTalk();
          setState(() {
            _result += '\n카카오톡 로그인 성공!';
          });
        } catch (e) {
          setState(() {
            _result += '\n카카오톡 로그인 실패: $e';
          });
          token = await UserApi.instance.loginWithKakaoAccount();
          setState(() {
            _result += '\n카카오 계정 로그인 성공!';
          });
        }
      } else {
        token = await UserApi.instance.loginWithKakaoAccount();
        setState(() {
          _result += '\n카카오 계정 로그인 성공!';
        });
      }

      setState(() {
        _result += '\n\n토큰 정보:';
        _result += '\n액세스 토큰: ${token.accessToken.substring(0, 20)}...';
        _result += '\n만료 시간: ${token.expiresAt}';
      });

      // 사용자 정보 가져오기
      try {
        User user = await UserApi.instance.me();
        setState(() {
          _result += '\n\n사용자 정보:';
          _result += '\nID: ${user.id}';
          _result += '\n닉네임: ${user.kakaoAccount?.profile?.nickname}';
          _result += '\n이메일: ${user.kakaoAccount?.email}';
        });
      } catch (e) {
        setState(() {
          _result += '\n\n사용자 정보 가져오기 실패: $e';
        });
      }

    } catch (e) {
      setState(() {
        _result = '카카오 로그인 실패:\n$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('카카오 로그인 테스트'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              onPressed: _testKakaoLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFEE500),
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.all(16),
              ),
              child: const Text('카카오 로그인 테스트'),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _result,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
