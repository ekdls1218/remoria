import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' as kakao;
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/api_constants.dart';
import '../models/user.dart';

class AuthService {
  static const _storage = FlutterSecureStorage();
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';

  /// 카카오 로그인
  Future<User?> loginWithKakao() async {
    try {
      debugPrint('=== 카카오 로그인 시작 ===');
      // 카카오톡 설치 여부 확인
      if (await kakao.isKakaoTalkInstalled()) {
        debugPrint('카카오톡이 설치되어 있음');
        try {
          // 카카오톡으로 로그인
          await kakao.UserApi.instance.loginWithKakaoTalk();
          debugPrint('카카오톡 로그인 성공');
        } catch (error) {
          debugPrint('카카오톡 로그인 실패: $error');
          // 카카오톡 로그인 실패 시 카카오 계정으로 로그인 시도
          try {
            await kakao.UserApi.instance.loginWithKakaoAccount();
            debugPrint('카카오 계정 로그인 성공');
          } catch (e) {
            debugPrint('카카오 계정 로그인도 실패: $e');
            return null;
          }
        }
      } else {
        debugPrint('카카오톡이 설치되어 있지 않음');
        // 카카오톡이 설치되어 있지 않으면 카카오 계정으로 로그인
        try {
          await kakao.UserApi.instance.loginWithKakaoAccount();
          debugPrint('카카오 계정 로그인 성공');
        } catch (e) {
          debugPrint('카카오 계정 로그인 실패: $e');
          return null;
        }
      }
    
    debugPrint('카카오 로그인 성공');

      // 액세스 토큰 확인
      final token = await kakao.TokenManagerProvider.instance.manager.getToken();
      debugPrint('카카오 토큰 획듍: ${token?.accessToken != null}');
      
      if (token == null) {
        throw Exception('Failed to get Kakao token');
      }

      // 서버에 카카오 토큰 전송하여 JWT 토큰 받기
      debugPrint('카카오 로그인 시도 - URL: ${ApiConstants.baseUrl}${ApiConstants.kakaoLogin}');
      debugPrint('카카오 액세스 토큰: ${token.accessToken}');
      
      http.Response response;
      try {
        response = await http.post(
          Uri.parse('${ApiConstants.baseUrl}${ApiConstants.kakaoLogin}'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'access_token': token.accessToken}),
        ).timeout(const Duration(seconds: 10));
        
        debugPrint('서버 응답 상태: ${response.statusCode}');
        debugPrint('서버 응답 본문: ${response.body}');
      } catch (e) {
        debugPrint('서버 통신 에러: $e');
        throw Exception('서버 연결 실패: $e');
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // JWT 토큰 저장
        await _storage.write(key: _accessTokenKey, value: data['access_token']);
        await _storage.write(key: _refreshTokenKey, value: data['refresh_token']);
        
        debugPrint('JWT 토큰 저장 완료');
        debugPrint('Access Token: ${data['access_token']?.substring(0, 20)}...');
      
      // 사용자 정보 반환
      return User.fromJson(data['user']);
      } else {
        throw Exception('Server login failed: ${response.body}');
      }
    } catch (error) {
      debugPrint('로그인 에러: $error');
      return null;
    }
  }

  /// 로그아웃
  Future<void> logout() async {
    try {
      // 카카오 로그아웃
      await kakao.UserApi.instance.logout();
      
      // 저장된 토큰 삭제
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
    } catch (error) {
      debugPrint('로그아웃 에러: $error');
    }
  }

  /// 저장된 액세스 토큰 가져오기
  Future<String?> getAccessToken() async {
    return await _storage.read(key: _accessTokenKey);
  }

  /// 저장된 리프레시 토큰 가져오기
  Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  /// 토큰 갱신
  Future<bool> refreshAccessToken() async {
    try {
      debugPrint('[토큰 갱신] 시작');
      final refreshToken = await getRefreshToken();
      if (refreshToken == null) {
        debugPrint('[토큰 갱신] 리프레시 토큰 없음');
        return false;
      }

      debugPrint('[토큰 갱신] 서버 요청: ${ApiConstants.baseUrl}${ApiConstants.refreshToken}');
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}${ApiConstants.refreshToken}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh_token': refreshToken}),
      );

      debugPrint('[토큰 갱신] 응답 상태: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await _storage.write(key: _accessTokenKey, value: data['access_token']);
        debugPrint('[토큰 갱신] 성공');
        return true;
      } else {
        debugPrint('[토큰 갱신] 실패: ${response.body}');
        // 토큰 갱신 실패 시 저장된 토큰 삭제
        await _storage.delete(key: _accessTokenKey);
        await _storage.delete(key: _refreshTokenKey);
        return false;
      }
    } catch (error) {
      debugPrint('[토큰 갱신] 에러: $error');
      return false;
    }
  }

  /// 사용자 프로필 가져오기
  Future<User?> getUserProfile() async {
    try {
      final accessToken = await getAccessToken();
      if (accessToken == null) return null;

      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}${ApiConstants.userProfile}'),
        headers: {
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return User.fromJson(data);
      } else if (response.statusCode == 401) {
        // 토큰이 만료된 경우 갱신 시도
        if (await refreshAccessToken()) {
          return getUserProfile(); // 재귀 호출
        }
      }
      return null;
    } catch (error) {
      debugPrint('프로필 가져오기 에러: $error');
      return null;
    }
  }
}
