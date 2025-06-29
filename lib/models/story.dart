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
    required this.commentsCount,
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    return Story(
      id: json['id'],
      userId: json['user_id'],
      guideId: json['guide_id'],
      title: json['title'],
      content: json['content'],
      mediaType: MediaType.values.firstWhere(
        (e) => e.name == json['media_type'],
      ),
      mediaUrl: json['media_url'],
      thumbnailUrl: json['thumbnail_url'],
      category: json['category'],
      regionId: json['region_id'],
      viewCount: json['view_count'],
      likeCount: json['like_count'],
      isActive: json['is_active'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      authorNickname: json['author_nickname'],
      authorProfileImage: json['author_profile_image'],
      regionName: json['region_name'],
      isLiked: json['is_liked'],
      commentsCount: json['comments_count'],
    );
  }

  Story copyWith({
    bool? isLiked,
    int? likeCount,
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
      viewCount: viewCount,
      likeCount: likeCount ?? this.likeCount,
      isActive: isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
      authorNickname: authorNickname,
      authorProfileImage: authorProfileImage,
      regionName: regionName,
      isLiked: isLiked ?? this.isLiked,
      commentsCount: commentsCount,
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
