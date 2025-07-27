import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import '../constants/api_constants.dart';
import '../models/story.dart';
import 'auth_service.dart';
import '../data/region_data.dart';

class StoryService {
  static final _authService = AuthService();

  /// 미디어 파일 업로드
  Future<Map<String, dynamic>?> uploadMedia(File file) async {
    try {
      // 가이드 상태 확인
      final userProfile = await _authService.getUserProfile();
      if (userProfile != null) {
        debugPrint('파일 업로드 - 현재 사용자: ${userProfile.nickname} (${userProfile.id})');
      }
      
      var token = await _authService.getAccessToken();
      if (token == null) {
        debugPrint('파일 업로드 실패: 토큰 없음');
        return null;
      }

      final uri = Uri.parse('${ApiConstants.baseUrl}/stories/upload/');
      debugPrint('파일 업로드 - 토큰 확인: ${token.substring(0, 20)}...');
      debugPrint('파일 업로드 - URL: ${uri.toString()}');
      
      var request = http.MultipartRequest('POST', uri);
      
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
      
      var response = await request.send();
      final responseData = await response.stream.bytesToString();
      
      // 401 에러 시 토큰 갱신 후 재시도
      if (response.statusCode == 401) {
        debugPrint('파일 업로드 실패: 401 - 토큰 갱신 시도');
        
        if (await _authService.refreshAccessToken()) {
          token = await _authService.getAccessToken();
          if (token != null) {
            // 새 요청 생성
            request = http.MultipartRequest('POST', uri);
            request.headers['Authorization'] = 'Bearer $token';
            
            request.files.add(
              await http.MultipartFile.fromPath(
                'file',
                file.path,
                contentType: http_parser.MediaType.parse(mimeType),
              ),
            );
            
            response = await request.send();
            final newResponseData = await response.stream.bytesToString();
            
            if (response.statusCode == 200) {
              return jsonDecode(newResponseData);
            } else {
              debugPrint('파일 업로드 재시도 실패: ${response.statusCode}');
              debugPrint('응답: $newResponseData');
            }
          }
        }
      } else if (response.statusCode == 200) {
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

  /// 지역 이름으로 지역 ID 검색
  Future<String?> findRegionIdByName(String cityName) async {
    try {
      final token = await _authService.getAccessToken();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final uri = Uri.parse('${ApiConstants.baseUrl}/regions/search-by-name')
          .replace(queryParameters: {'city': cityName});

      final response = await http.get(uri, headers: headers);
      
      if (response.statusCode == 200) {
        final List<dynamic> regions = jsonDecode(response.body);
        if (regions.isNotEmpty) {
          return regions[0]['id'];
        }
      }
    } catch (error) {
      debugPrint('지역 ID 검색 에러: $error');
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
    String? regionName, // 지역 이름 (예: 서울, 부산 등)
    String? region1, // 큰 지역 (수도권, 강원 등)
    String? region2, // 세부 도시
  }) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return false;

      // 새로운 지역 구조에 망게 region_id1, region_id2 설정
      String? finalRegion1 = region1;
      String? finalRegion2 = region2;
      
      // region1, region2가 직접 전달되지 않은 경우에만 regionName으로 찾기
      if (finalRegion1 == null && finalRegion2 == null && regionName != null) {
        // regionName은 도시명 (예: 서울, 부산)
        finalRegion2 = regionName;
        // 해당 도시가 어떤 카테고리에 속하는지 찾기
        finalRegion1 = RegionData.getCategoryByCity(regionName);
        
        if (finalRegion1 == null) {
          debugPrint('지역 카테고리를 찾을 수 없음: $regionName');
          return false;
        }
      }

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
          'region_id1': finalRegion1,
          'region_id2': finalRegion2,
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
          'region_id1': finalRegion1,
          'region_id2': finalRegion2,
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
