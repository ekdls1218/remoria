import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _user;
  bool _isLoading = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;

  /// 카카오 로그인
  Future<bool> loginWithKakao() async {
    _isLoading = true;
    notifyListeners();

    try {
      debugPrint('AuthProvider: 카카오 로그인 시작');
      _user = await _authService.loginWithKakao();
      debugPrint('AuthProvider: 로그인 결과 - 사용자: $_user');
      return _user != null;
    } catch (e) {
      debugPrint('AuthProvider: 로그인 에러 - $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 로그아웃
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.logout();
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 사용자 프로필 업데이트
  Future<void> updateUserProfile() async {
    _user = await _authService.getUserProfile();
    notifyListeners();
  }

  /// 자동 로그인 확인
  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      _user = await _authService.getUserProfile();
      if (_user == null) {
        // 토큰이 없거나 만료된 경우
        debugPrint('AuthProvider: 자동 로그인 실패');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// 인증 오류 처리
  void handleAuthError() {
    debugPrint('AuthProvider: 인증 오류 발생 - 로그아웃 처리');
    _user = null;
    notifyListeners();
  }
}
