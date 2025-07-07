import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import '../constants/api_constants.dart';
import '../models/story.dart';
import 'auth_service.dart';

class StoryService {
  static final _authService = AuthService();

  /// 미디어 파일 업로드
  Future<Map<String, dynamic>?> uploadMedia(File file) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return null;

      final uri = Uri.parse('${ApiConstants.baseUrl}/stories/upload/');
      final request = http.MultipartRequest('POST', uri);
      
      request.headers['Authorization'] = 'Bearer $token';
      
      // 파일 확장자에 따른 MIME 타입 설정
      String mimeType = 'image/jpeg';
      final extension = file.path.split('.').last.toLowerCase();
      
      switch (extension) {
        case 'png':
          mimeType = 'image/png';
          break;
        case 'jpg':
        case 'jpeg':
          mimeType = 'image/jpeg';
          break;
        case 'gif':
          mimeType = 'image/gif';
          break;
        case 'mp4':
          mimeType = 'video/mp4';
          break;
        case 'avi':
          mimeType = 'video/avi';
          break;
        case 'mov':
          mimeType = 'video/quicktime';
          break;
        case 'pdf':
          mimeType = 'application/pdf';
          break;
        case 'mp3':
          mimeType = 'audio/mpeg';
          break;
        case 'wav':
          mimeType = 'audio/wav';
          break;
      }
      
      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          contentType: http_parser.MediaType.parse(mimeType),
        ),
      );
      
      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      
      if (response.statusCode == 200) {
        return jsonDecode(responseData);
      } else {
        debugPrint('파일 업로드 실패: ${response.statusCode}');
        debugPrint('응답: $responseData');
      }
    } catch (error) {
      debugPrint('미디어 업로드 에러: $error');
    }
    return null;
  }

  /// 스토리 생성
  Future<bool> createStory({
    required String title,
    String? content,
    required MediaType mediaType,
    required String mediaUrl,
    String? thumbnailUrl,
    String? category,
    String? regionId,
  }) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return false;

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/stories/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'title': title,
          'content': content,
          'media_type': mediaType.name,
          'media_url': mediaUrl,
          'thumbnail_url': thumbnailUrl,
          'category': category,
          'region_id': regionId,
        }),
      );

      if (response.statusCode == 200) {
        debugPrint('스토리 생성 성공');
        debugPrint('응답: ${response.body}');
        return true;
      } else {
        debugPrint('스토리 생성 실패: ${response.statusCode}');
        debugPrint('요청 body: ${jsonEncode({
          'title': title,
          'content': content,
          'media_type': mediaType.name,
          'media_url': mediaUrl,
          'thumbnail_url': thumbnailUrl,
          'category': category,
          'region_id': regionId,
        })}');
        debugPrint('응답: ${response.body}');
        return false;
      }
    } catch (error) {
      debugPrint('스토리 생성 에러: $error');
    }
    return false;
  }
  
  /// 내 스토리 목록 가져오기
  Future<List<Story>> getMyStories() async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) {
        debugPrint('내 스토리 로드 실패: 토큰 없음');
        return [];
      }

      debugPrint('내 스토리 요청 URL: ${ApiConstants.baseUrl}/stories/my');
      
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/stories/my'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      debugPrint('내 스토리 응답 상태: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('내 스토리 개수: ${data['total']}');
        debugPrint('스토리 데이터: ${data['stories']}');
        
        return (data['stories'] as List)
            .map((json) => Story.fromJson(json))
            .toList();
      } else {
        debugPrint('내 스토리 로드 실패: ${response.statusCode}');
        debugPrint('응답: ${response.body}');
        return [];
      }
    } catch (error) {
      debugPrint('내 스토리 로드 에러: $error');
      return [];
    }
  }
  
  /// 내 스토리 목록 가져오기 (페이지네이션)
  Future<Map<String, dynamic>> getMyStoriesWithPagination({
    required int skip,
    required int limit,
  }) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) {
        debugPrint('내 스토리 로드 실패: 토큰 없음');
        return {'stories': [], 'total': 0};
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/stories/my').replace(
        queryParameters: {
          'skip': skip.toString(),
          'limit': limit.toString(),
        },
      );
      
      debugPrint('내 스토리 요청 URL: $url');
      
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      debugPrint('내 스토리 응답 상태: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('내 스토리 개수: ${data['total']}');
        debugPrint('받아온 스토리 수: ${(data['stories'] as List).length}');
        
        return {
          'stories': (data['stories'] as List)
              .map((json) => Story.fromJson(json))
              .toList(),
          'total': data['total'],
        };
      } else {
        debugPrint('내 스토리 로드 실패: ${response.statusCode}');
        debugPrint('응답: ${response.body}');
        return {'stories': [], 'total': 0};
      }
    } catch (error) {
      debugPrint('내 스토리 로드 에러: $error');
      return {'stories': [], 'total': 0};
    }
  }
  
  /// 스토리 삭제
  Future<bool> deleteStory(String storyId) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return false;

      final response = await http.delete(
        Uri.parse('${ApiConstants.baseUrl}/stories/$storyId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        debugPrint('스토리 삭제 실패: ${response.statusCode}');
        return false;
      }
    } catch (error) {
      debugPrint('스토리 삭제 에러: $error');
      return false;
    }
  }
}
