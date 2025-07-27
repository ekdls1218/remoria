import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:story_book/constants/api_constants.dart';
import 'package:story_book/models/matching.dart';
import 'package:story_book/models/chat.dart';
import 'package:story_book/services/auth_service.dart';

class MatchingService {
  static const String baseUrl = '${ApiConstants.baseUrl}/matching';
  static final _authService = AuthService();
  
  // 가이드 신청
  static Future<Guide> applyForGuide(String bio) async {
    final token = await _authService.getAccessToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('$baseUrl/guides/apply'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'bio': bio,
      }),
    );

    if (response.statusCode == 200) {
      return Guide.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to apply for guide: ${response.body}');
    }
  }

  // 가이드 정보 조회
  static Future<Guide> getGuide(String guideId) async {
    final token = await _authService.getAccessToken();
    
    print('[MatchingService] Getting guide info for ID: $guideId');
    
    final response = await http.get(
      Uri.parse('$baseUrl/guides/$guideId'),
      headers: token != null ? {
        'Authorization': 'Bearer $token',
      } : {},
    );

    print('[MatchingService] Get guide response: ${response.statusCode} - ${response.body}');

    if (response.statusCode == 200) {
      return Guide.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to get guide: ${response.body}');
    }
  }

  // 매칭 요청 생성
  static Future<Map<String, dynamic>> createMatchingRequest({
    required String guideId,
    String? storyId,
    required MatchingType matchingType,
    required DateTime requestedDate,
    String? requestedTime,
    String? message,
  }) async {
    final token = await _authService.getAccessToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('$baseUrl/requests'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'guide_id': guideId,
        'story_id': storyId,
        'matching_type': matchingType.toString().split('.').last,
        'requested_date': requestedDate.toIso8601String().split('T')[0],
        'requested_time': requestedTime,
        'message': message,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 400) {
      // 400 에러는 비즈니스 로직 오류 (중복 신청 등)
      final errorData = jsonDecode(response.body);
      final detail = errorData['detail'] ?? 'Failed to create matching request';
      
      // 중복 매칭 신청 체크
      if (detail.toString().toLowerCase().contains('already has an active matching request')) {
        throw Exception('이미 이 가이드에게 매칭을 신청했습니다.');
      }
      
      throw Exception(detail);
    } else {
      throw Exception('매칭 요청에 실패했습니다. 다시 시도해주세요.');
    }
  }

  // 매칭 요청 목록 조회
  static Future<List<MatchingRequest>> getMatchingRequests({
    MatchingStatus? status,
    bool asGuide = false,
  }) async {
    var token = await _authService.getAccessToken();
    if (token == null) throw Exception('Not authenticated');

    String url = '$baseUrl/requests?as_guide=$asGuide';
    if (status != null) {
      url += '&status=${status.toString().split('.').last}';
    }

    print('[MatchingService] Getting matching requests: $url');

    var response = await http.get(
      Uri.parse(url),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    // 401 에러 시 토큰 갱신 후 재시도
    if (response.statusCode == 401) {
      print('[MatchingService] Token expired, refreshing...');
      if (await _authService.refreshAccessToken()) {
        token = await _authService.getAccessToken();
        if (token != null) {
          response = await http.get(
            Uri.parse(url),
            headers: {
              'Authorization': 'Bearer $token',
            },
          );
        }
      }
    }

    print('[MatchingService] Matching requests response: ${response.statusCode}');
    print('[MatchingService] Response body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return (data['requests'] as List)
          .map((json) => MatchingRequest.fromJson(json))
          .toList();
    } else {
      throw Exception('Failed to get matching requests');
    }
  }

  // 매칭 요청 상태 업데이트 (가이드용)
  static Future<Map<String, dynamic>> updateMatchingStatus(
    String requestId,
    MatchingStatus status,
  ) async {
    var token = await _authService.getAccessToken();
    if (token == null) throw Exception('Not authenticated');

    print('[MatchingService] Updating matching request $requestId to ${status.toString().split('.').last}');

    var response = await http.patch(
      Uri.parse('$baseUrl/requests/$requestId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'status': status.toString().split('.').last,
      }),
    );

    // 401 에러 시 토큰 갱신 후 재시도
    if (response.statusCode == 401) {
      print('[MatchingService] Token expired, refreshing...');
      if (await _authService.refreshAccessToken()) {
        token = await _authService.getAccessToken();
        if (token != null) {
          response = await http.patch(
            Uri.parse('$baseUrl/requests/$requestId'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'status': status.toString().split('.').last,
            }),
          );
        }
      }
    }

    print('[MatchingService] Update response: ${response.statusCode} - ${response.body}');

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update matching status: ${response.body}');
    }
  }

  // 채팅방 목록 조회
  static Future<List<ChatRoom>> getChatRooms() async {
    var token = await _authService.getAccessToken();
    if (token == null) throw Exception('Not authenticated');

    var response = await http.get(
      Uri.parse('$baseUrl/chat-rooms'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    // 401 에러 시 토큰 갱신 후 재시도
    if (response.statusCode == 401) {
      print('[MatchingService] Token expired, refreshing...');
      if (await _authService.refreshAccessToken()) {
        token = await _authService.getAccessToken();
        if (token != null) {
          response = await http.get(
            Uri.parse('$baseUrl/chat-rooms'),
            headers: {
              'Authorization': 'Bearer $token',
            },
          );
        }
      }
    }

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return (data['rooms'] as List)
          .map((json) => ChatRoom.fromJson(json))
          .toList();
    } else {
      throw Exception('Failed to get chat rooms');
    }
  }

  // 채팅방 정보 조회
  static Future<ChatRoom> getChatRoom(String roomId) async {
    var token = await _authService.getAccessToken();
    if (token == null) throw Exception('Not authenticated');

    var response = await http.get(
      Uri.parse('$baseUrl/chat-rooms/$roomId'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    // 401 에러 시 토큰 갱신 후 재시도
    if (response.statusCode == 401) {
      print('[MatchingService] Token expired, refreshing...');
      if (await _authService.refreshAccessToken()) {
        token = await _authService.getAccessToken();
        if (token != null) {
          response = await http.get(
            Uri.parse('$baseUrl/chat-rooms/$roomId'),
            headers: {
              'Authorization': 'Bearer $token',
            },
          );
        }
      }
    }

    if (response.statusCode == 200) {
      return ChatRoom.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to get chat room');
    }
  }

  // 채팅 메시지 조회
  static Future<List<ChatMessage>> getChatMessages(
    String roomId, {
    int limit = 50,
    int offset = 0,
  }) async {
    var token = await _authService.getAccessToken();
    if (token == null) throw Exception('Not authenticated');

    var response = await http.get(
      Uri.parse('$baseUrl/chat-rooms/$roomId/messages?limit=$limit&offset=$offset'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    // 401 에러 시 토큰 갱신 후 재시도
    if (response.statusCode == 401) {
      print('[MatchingService] Token expired, refreshing...');
      if (await _authService.refreshAccessToken()) {
        token = await _authService.getAccessToken();
        if (token != null) {
          response = await http.get(
            Uri.parse('$baseUrl/chat-rooms/$roomId/messages?limit=$limit&offset=$offset'),
            headers: {
              'Authorization': 'Bearer $token',
            },
          );
        }
      }
    }

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return (data['messages'] as List)
          .map((json) => ChatMessage.fromJson(json))
          .toList();
    } else {
      throw Exception('Failed to get chat messages');
    }
  }

  // 채팅 메시지 전송
  static Future<ChatMessage> sendMessage(String roomId, String message) async {
    final token = await _authService.getAccessToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('$baseUrl/chat-rooms/$roomId/messages'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'message': message,
      }),
    );

    if (response.statusCode == 200) {
      return ChatMessage.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to send message: ${response.body}');
    }
  }

  // 매칭 요청 삭제 (매칭 끊기)
  static Future<bool> deleteMatchingRequest(String requestId) async {
    var token = await _authService.getAccessToken();
    if (token == null) throw Exception('Not authenticated');

    print('[MatchingService] Deleting matching request: $requestId');
    print('[MatchingService] URL: $baseUrl/requests/$requestId');
    
    var response = await http.delete(
      Uri.parse('$baseUrl/requests/$requestId'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );
    
    // 401 에러 시 토큰 갱신 후 재시도
    if (response.statusCode == 401) {
      print('[MatchingService] Token expired, refreshing...');
      if (await _authService.refreshAccessToken()) {
        token = await _authService.getAccessToken();
        if (token != null) {
          response = await http.delete(
            Uri.parse('$baseUrl/requests/$requestId'),
            headers: {
              'Authorization': 'Bearer $token',
            },
          );
        }
      }
    }
    
    print('[MatchingService] Delete response status: ${response.statusCode}');
    print('[MatchingService] Delete response body: ${response.body}');

    return response.statusCode == 200;
  }

  // 가이드인지 확인
  static Future<Guide?> checkIfGuide(String userId) async {
    try {
      var token = await _authService.getAccessToken();
      if (token == null) return null;

      // 사용자의 가이드 정보 직접 조회
      var response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/users/$userId/guide'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      // 401 에러 시 토큰 갱신 후 재시도
      if (response.statusCode == 401) {
        print('[MatchingService] Token expired, refreshing...');
        if (await _authService.refreshAccessToken()) {
          token = await _authService.getAccessToken();
          if (token != null) {
            response = await http.get(
              Uri.parse('${ApiConstants.baseUrl}/users/$userId/guide'),
              headers: {
                'Authorization': 'Bearer $token',
              },
            );
          }
        }
      }

      print('[MatchingService] Get user guide response: ${response.statusCode}');

      if (response.statusCode == 200) {
        return Guide.fromJson(jsonDecode(response.body));
      } else if (response.statusCode == 404) {
        // 가이드가 아님
        return null;
      } else {
        print('[MatchingService] Error getting user guide: ${response.body}');
        return null;
      }
    } catch (e) {
      print('[MatchingService] Error checking guide status: $e');
      return null;
    }
  }
}
