import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../models/story.dart';
import 'auth_service.dart';

class UserService {
  static final _authService = AuthService();

  /// 가이드 상태 확인
  Future<Map<String, dynamic>?> getGuideStatus() async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return null;

      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/users/guide-status'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (error) {
      debugPrint('가이드 상태 확인 에러: $error');
    }
    return null;
  }

  /// 가이드 신청
  Future<bool> applyForGuide(String bio, String region) async {
    // print("applyForGuide: " +bio + region);
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return false;

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/matching/guides/apply'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'bio': bio,
          'region': region
        }),
      );


      return response.statusCode == 200;
    } catch (error) {
      debugPrint('가이드 신청 에러: $error');
    }
    return false;
  }

  /// 프로필 업데이트
  Future<bool> updateProfile({
    String? nickname,
    String? profileImage,
  }) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return false;

      final body = <String, dynamic>{};
      if (nickname != null) body['nickname'] = nickname;
      if (profileImage != null) body['profile_image'] = profileImage;

      final response = await http.patch(
        Uri.parse('${ApiConstants.baseUrl}/users/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      return response.statusCode == 200;
    } catch (error) {
      debugPrint('프로필 업데이트 에러: $error');
    }
    return false;
  }

  /// 좋아요한 스토리 목록
  Future<List<Story>> getLikedStories({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return [];

      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/users/liked-stories?page=$page&limit=$limit'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['stories'] as List)
            .map((json) => Story.fromJson(json))
            .toList();
      }
    } catch (error) {
      debugPrint('좋아요 스토리 조회 에러: $error');
    }
    return [];
  }

  /// 내 스토리 목록 (가이드용)
  Future<List<Story>> getMyStories({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return [];

      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/users/my-stories?page=$page&limit=$limit'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['stories'] as List)
            .map((json) => Story.fromJson(json))
            .toList();
      }
    } catch (error) {
      debugPrint('내 스토리 조회 에러: $error');
    }
    return [];
  }
}
