import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/story.dart';
import '../models/simple_region.dart';
import '../constants/api_constants.dart';
import '../services/auth_service.dart';

class StoryProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  
  List<Story> _stories = [];
  List<Story> _regionalStories = [];
  bool _isLoading = false;
  bool _isLoadingRegional = false;
  bool _hasMore = true;
  int _currentPage = 1;
  String? _selectedRegionId;
  SortOrder _sortOrder = SortOrder.latest;

  List<Story> get stories => _stories;
  List<Story> get regionalStories => _regionalStories;
  bool get isLoading => _isLoading;
  bool get isLoadingRegional => _isLoadingRegional;
  bool get hasMore => _hasMore;

  /// 스토리 목록 로드
  Future<void> loadStories({bool refresh = true, int limit = 20}) async {
    if (_isLoading) return;

    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final token = await _authService.getAccessToken();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final queryParams = {
        'page': _currentPage.toString(),
        'limit': limit.toString(),
        'sort': _sortOrder.name,
        if (_selectedRegionId != null) 'region_id': _selectedRegionId!,
      };

      final uri = Uri.parse('${ApiConstants.baseUrl}/stories')
          .replace(queryParameters: queryParams);

      final response = await http.get(uri, headers: headers);
      
      debugPrint('스토리 요청 URL: $uri');
      debugPrint('응답 상태 코드: ${response.statusCode}');
      debugPrint('응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('Stories API Response: ${response.body}');
        final List<Story> newStories = (data['stories'] as List)
            .map((json) => Story.fromJson(json))
            .toList();

        if (refresh) {
          _stories = newStories;
        } else {
          _stories.addAll(newStories);
        }

        _hasMore = newStories.length >= limit;
        _currentPage++;
      }
    } catch (error) {
      debugPrint('스토리 로드 에러: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 지역별 인기 스토리 로드
  Future<void> loadRegionalStories(SimpleRegion? region) async {
    _isLoadingRegional = true;
    notifyListeners();

    try {
      final token = await _authService.getAccessToken();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final queryParams = {
        'page': '1',
        'limit': '10',
        'sort': 'popular', // 인기순으로 고정
      };
      
      // 지역이 선택되면 해당 시 이름으로 필터링
      if (region != null && region.name != null) {
        queryParams['city'] = region.name;
      }

      final uri = Uri.parse('${ApiConstants.baseUrl}/stories')
          .replace(queryParameters: queryParams);

      final response = await http.get(uri, headers: headers);
      
      debugPrint('지역별 스토리 요청 URL: $uri');
      debugPrint('응답 상태 코드: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _regionalStories = (data['stories'] as List)
            .map((json) => Story.fromJson(json))
            .toList();
      } else {
        _regionalStories = [];
      }
    } catch (error) {
      debugPrint('지역별 스토리 로드 에러: $error');
      _regionalStories = [];
    } finally {
      _isLoadingRegional = false;
      notifyListeners();
    }
  }

  /// 추가 스토리 로드
  Future<void> loadMoreStories({int limit = 20}) async {
    if (!_hasMore || _isLoading) return;
    await loadStories(refresh: false, limit: limit);
  }

  /// 지역 설정
  void setSelectedRegion(String? regionId) {
    _selectedRegionId = regionId;
    loadStories(limit: 10);
  }

  /// 정렬 순서 설정
  void setSortOrder(SortOrder order) {
    _sortOrder = order;
    loadStories(limit: 10);
  }

  /// 좋아요 토글
  Future<bool> toggleLike(String storyId) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return false;

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/stories/$storyId/like'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final isLiked = data['is_liked'] as bool;
        final likeCount = data['like_count'] as int;

        // 스토리 업데이트
        final index = _stories.indexWhere((s) => s.id == storyId);
        if (index != -1) {
          _stories[index] = _stories[index].copyWith(
            isLiked: isLiked,
            likeCount: likeCount,
          );
          notifyListeners();
        }

        return true;
      }
    } catch (error) {
      debugPrint('좋아요 토글 에러: $error');
    }
    return false;
  }

  /// 북마크 토글
  Future<bool> toggleBookmark(String storyId) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return false;

      debugPrint('Toggling bookmark for story: $storyId');
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/stories/$storyId/bookmark'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      debugPrint('Bookmark toggle response: ${response.statusCode} - ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final isBookmarked = data['is_bookmarked'] as bool;

        // 스토리 업데이트
        final index = _stories.indexWhere((s) => s.id == storyId);
        if (index != -1) {
          _stories[index] = _stories[index].copyWith(
            isBookmarked: isBookmarked,
          );
          notifyListeners();
        }

        return true;
      }
    } catch (error) {
      debugPrint('북마크 토글 에러: $error');
    }
    return false;
  }

  /// 내 북마크 목록 조회
  Future<List<Story>> getMyBookmarks({int page = 1}) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) {
        debugPrint('No auth token for bookmarks');
        return [];
      }

      debugPrint('Fetching bookmarks page: $page');
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/stories/bookmarks/me?page=$page&limit=20'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      debugPrint('Bookmarks response: ${response.statusCode} - ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<Story> bookmarks = (data['stories'] as List)
            .map((json) => Story.fromJson(json))
            .toList();
        debugPrint('Loaded ${bookmarks.length} bookmarks');
        return bookmarks;
      }
    } catch (error) {
      debugPrint('북마크 목록 조회 에러: $error');
    }
    return [];
  }

  /// 댓글 작성
  Future<Comment?> createComment(String storyId, String content, {String? parentId}) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return null;

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/stories/$storyId/comments'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'content': content,
          if (parentId != null) 'parent_id': parentId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Comment.fromJson(data);
      }
    } catch (error) {
      debugPrint('댓글 작성 에러: $error');
    }
    return null;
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
        // 로컬 리스트에서도 제거
        _stories.removeWhere((s) => s.id == storyId);
        notifyListeners();
        return true;
      }
    } catch (error) {
      debugPrint('스토리 삭제 에러: $error');
    }
    return false;
  }

  /// 스토리 신고
  Future<bool> reportStory(String storyId, String reason, {String? description}) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null) return false;

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/stories/$storyId/report'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'reason': reason,
          if (description != null) 'description': description,
        }),
      );

      return response.statusCode == 200;
    } catch (error) {
      debugPrint('스토리 신고 에러: $error');
    }
    return false;
  }

  /// 댓글 수 업데이트
  void updateStoryCommentsCount(String storyId, int newCount) {
    final index = _stories.indexWhere((s) => s.id == storyId);
    if (index != -1) {
      _stories[index] = _stories[index].copyWith(
        commentsCount: newCount,
      );
      notifyListeners();
    }
  }

  /// 댓글 목록 조회
  Future<List<Comment>> getComments(String storyId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/stories/$storyId/comments'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Comment.fromJson(json)).toList();
      }
    } catch (error) {
      debugPrint('댓글 조회 에러: $error');
    }
    return [];
  }



  /// 지역별 스토리 목록 조회 (페이지네이션 지원)
  Future<List<Story>> getRegionalStories({
    required String cityName,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final token = await _authService.getAccessToken();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final queryParams = {
        'city': cityName,
        'page': page.toString(),
        'limit': limit.toString(),
        'sort': 'latest',
      };

      final uri = Uri.parse('${ApiConstants.baseUrl}/stories')
          .replace(queryParameters: queryParams);

      final response = await http.get(uri, headers: headers);
      
      debugPrint('지역별 스토리 요청 URL: $uri');
      debugPrint('응답 상태 코드: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['stories'] as List)
            .map((json) => Story.fromJson(json))
            .toList();
      }
    } catch (error) {
      debugPrint('지역별 스토리 조회 에러: $error');
    }
    return [];
  }

  /// 지역 카테고리별 스토리 목록 조회 (region_id1 기준)
  Future<Map<String, dynamic>> getStoriesByRegion({
    required String regionCategory,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final token = await _authService.getAccessToken();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final queryParams = {
        'region_category': regionCategory,
        'page': page.toString(),
        'limit': limit.toString(),
        'sort': 'popular', // 인기순으로 정렬
      };

      final uri = Uri.parse('${ApiConstants.baseUrl}/stories')
          .replace(queryParameters: queryParams);

      final response = await http.get(uri, headers: headers);
      
      debugPrint('지역 카테고리별 스토리 요청 URL: $uri');
      debugPrint('응답 상태 코드: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<Story> stories = (data['stories'] as List)
            .map((json) => Story.fromJson(json))
            .toList();
        
        return {
          'stories': stories,
          'total': data['total'] ?? stories.length,
          'page': data['page'] ?? page,
          'limit': data['limit'] ?? limit,
        };
      }
    } catch (error) {
      debugPrint('지역 카테고리별 스토리 조회 에러: $error');
    }
    return {
      'stories': <Story>[],
      'total': 0,
      'page': page,
      'limit': limit,
    };
  }

  /// 도시별 스토리 목록 조회 (region_id2 기준)
  Future<Map<String, dynamic>> getStoriesByCity({
    required String city,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final token = await _authService.getAccessToken();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final queryParams = {
        'city': city,
        'page': page.toString(),
        'limit': limit.toString(),
        'sort': 'popular', // 인기순으로 정렬
      };

      final uri = Uri.parse('${ApiConstants.baseUrl}/stories')
          .replace(queryParameters: queryParams);

      final response = await http.get(uri, headers: headers);
      
      debugPrint('도시별 스토리 요청 URL: $uri');
      debugPrint('응답 상태 코드: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<Story> stories = (data['stories'] as List)
            .map((json) => Story.fromJson(json))
            .toList();
        
        return {
          'stories': stories,
          'total': data['total'] ?? stories.length,
          'page': data['page'] ?? page,
          'limit': data['limit'] ?? limit,
        };
      }
    } catch (error) {
      debugPrint('도시별 스토리 조회 에러: $error');
    }
    return {
      'stories': <Story>[],
      'total': 0,
      'page': page,
      'limit': limit,
    };
  }
  
  /// 조회수 증가
  Future<void> incrementViewCount(String storyId) async {
    try {
      final token = await _authService.getAccessToken();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/stories/$storyId/view'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final viewCount = data['view_count'] as int;

        // 스토리 업데이트
        final index = _stories.indexWhere((s) => s.id == storyId);
        if (index != -1) {
          _stories[index] = _stories[index].copyWith(
            viewCount: viewCount,
          );
          notifyListeners();
        }
        
        debugPrint('조회수 업데이트: $storyId - $viewCount회');
      }
    } catch (error) {
      debugPrint('조회수 증가 에러: $error');
    }
  }
}
