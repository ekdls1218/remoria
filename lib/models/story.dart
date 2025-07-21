import '../constants/api_constants.dart';

class Story {
  final String id;
  final String userId;
  final String? guideId;
  final String title;
  final String? content;
  final MediaType mediaType;
  final String mediaUrl;
  final String? thumbnailUrl;
  final String? category;
  final String? regionId;
  final int viewCount;
  final int likeCount;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // 추가 정보
  final String authorNickname;
  final String? authorProfileImage;
  final String? regionName;
  final bool isLiked;
  final bool isBookmarked;
  final int commentsCount;

  Story({
    required this.id,
    required this.userId,
    this.guideId,
    required this.title,
    this.content,
    required this.mediaType,
    required this.mediaUrl,
    this.thumbnailUrl,
    this.category,
    this.regionId,
    required this.viewCount,
    required this.likeCount,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.authorNickname,
    this.authorProfileImage,
    this.regionName,
    required this.isLiked,
    required this.isBookmarked,
    required this.commentsCount,
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    // 서버 URL을 기준으로 전체 URL 생성
    String? thumbnailUrl = json['thumbnail_url'];
    String? mediaUrl = json['media_url'];
    
    // 디버깅
    print('Raw thumbnail URL from JSON: $thumbnailUrl');
    print('Raw media URL from JSON: $mediaUrl');
    
    // 상대 경로인 경우 전체 URL로 변환
    // ApiConstants에서 baseUrl 가져오기
    final baseUrlWithoutApi = ApiConstants.baseUrl.replaceFirst('/api/v1', '');
    
    if (thumbnailUrl != null && thumbnailUrl.isNotEmpty && !thumbnailUrl.startsWith('http')) {
      thumbnailUrl = '$baseUrlWithoutApi$thumbnailUrl';
    }
    
    if (mediaUrl != null && mediaUrl.isNotEmpty && !mediaUrl.startsWith('http')) {
      mediaUrl = '$baseUrlWithoutApi$mediaUrl';
    }
    
    print('Processed thumbnail URL: $thumbnailUrl');
    print('Processed media URL: $mediaUrl');
    
    // MediaType 안전하게 파싱
    MediaType mediaType;
    try {
      final mediaTypeString = json['media_type'] ?? 'image';
      mediaType = MediaType.values.firstWhere(
        (e) => e.name == mediaTypeString,
        orElse: () => MediaType.image,
      );
    } catch (e) {
      print('MediaType 파싱 오류: $e');
      mediaType = MediaType.image;
    }
    
    return Story(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      guideId: json['guide_id'],
      title: json['title'] ?? '제목 없음',
      content: json['content'],
      mediaType: mediaType,
      mediaUrl: mediaUrl ?? '',
      thumbnailUrl: thumbnailUrl,
      category: json['category'],
      regionId: json['region_id'],
      viewCount: json['view_count'] ?? 0,
      likeCount: json['like_count'] ?? 0,
      isActive: json['is_active'] ?? true,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '') ?? DateTime.now(),
      authorNickname: json['author_nickname'] ?? json['author_name'] ?? json['user_nickname'] ?? 'Unknown',
      authorProfileImage: json['author_profile_image'],
      regionName: json['region_name'],
      isLiked: json['is_liked'] ?? false,
      isBookmarked: json['is_bookmarked'] ?? false,
      commentsCount: json['comments_count'] ?? 0,
    );
  }

  Story copyWith({
    bool? isLiked,
    bool? isBookmarked,
    int? likeCount,
    int? commentsCount,
    int? viewCount,
  }) {
    return Story(
      id: id,
      userId: userId,
      guideId: guideId,
      title: title,
      content: content,
      mediaType: mediaType,
      mediaUrl: mediaUrl,
      thumbnailUrl: thumbnailUrl,
      category: category,
      regionId: regionId,
      viewCount: viewCount ?? this.viewCount,
      likeCount: likeCount ?? this.likeCount,
      isActive: isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
      authorNickname: authorNickname,
      authorProfileImage: authorProfileImage,
      regionName: regionName,
      isLiked: isLiked ?? this.isLiked,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      commentsCount: commentsCount ?? this.commentsCount,
    );
  }
}

enum MediaType {
  video,
  image,
  pdf,
  audio,
}

enum SortOrder {
  latest,
  popular,
}

class Comment {
  final String id;
  final String storyId;
  final String userId;
  final String userNickname;
  final String? userProfileImage;
  final String content;
  final String? parentId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<Comment> replies;

  Comment({
    required this.id,
    required this.storyId,
    required this.userId,
    required this.userNickname,
    this.userProfileImage,
    required this.content,
    this.parentId,
    required this.createdAt,
    required this.updatedAt,
    this.replies = const [],
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'],
      storyId: json['story_id'],
      userId: json['user_id'],
      userNickname: json['user_nickname'],
      userProfileImage: json['user_profile_image'],
      content: json['content'],
      parentId: json['parent_id'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      replies: (json['replies'] as List?)
          ?.map((e) => Comment.fromJson(e))
          .toList() ?? [],
    );
  }
}
