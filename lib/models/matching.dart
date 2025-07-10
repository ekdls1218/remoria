enum MatchingType {
  online_chat,
  guide_tour,
  home_visit,
}

enum MatchingStatus {
  pending,
  accepted,
  rejected,
  completed,
  cancelled,
}

class MatchingRequest {
  final String id;
  final String userId;
  final String guideId;
  final String? storyId;
  final MatchingType matchingType;
  final MatchingStatus status;
  final DateTime requestedDate;
  final String? requestedTime;
  final String? message;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // 추가 정보
  final String userNickname;
  final String? userProfileImage;
  final String guideNickname;
  final String? guideProfileImage;
  final String? storyTitle;
  final String? chatRoomId;

  MatchingRequest({
    required this.id,
    required this.userId,
    required this.guideId,
    this.storyId,
    required this.matchingType,
    required this.status,
    required this.requestedDate,
    this.requestedTime,
    this.message,
    required this.createdAt,
    required this.updatedAt,
    required this.userNickname,
    this.userProfileImage,
    required this.guideNickname,
    this.guideProfileImage,
    this.storyTitle,
    this.chatRoomId,
  });

  factory MatchingRequest.fromJson(Map<String, dynamic> json) {
    return MatchingRequest(
      id: json['id'],
      userId: json['user_id'],
      guideId: json['guide_id'],
      storyId: json['story_id'],
      matchingType: MatchingType.values.firstWhere(
        (e) => e.toString().split('.').last == json['matching_type'],
      ),
      status: MatchingStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
      ),
      requestedDate: DateTime.parse(json['requested_date']),
      requestedTime: json['requested_time'],
      message: json['message'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      userNickname: json['user_nickname'],
      userProfileImage: json['user_profile_image'],
      guideNickname: json['guide_nickname'],
      guideProfileImage: json['guide_profile_image'],
      storyTitle: json['story_title'],
      chatRoomId: json['chat_room_id'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'guide_id': guideId,
      'story_id': storyId,
      'matching_type': matchingType.toString().split('.').last,
      'requested_date': requestedDate.toIso8601String().split('T')[0],
      'requested_time': requestedTime,
      'message': message,
    };
  }
}

class Guide {
  final String id;
  final String userId;
  final String? bio;
  final double rating;
  final int totalReviews;
  final bool isApproved;
  final DateTime createdAt;
  
  // User 정보
  final String nickname;
  final String? profileImage;

  Guide({
    required this.id,
    required this.userId,
    this.bio,
    required this.rating,
    required this.totalReviews,
    required this.isApproved,
    required this.createdAt,
    required this.nickname,
    this.profileImage,
  });

  factory Guide.fromJson(Map<String, dynamic> json) {
    return Guide(
      id: json['id'],
      userId: json['user_id'],
      bio: json['bio'],
      rating: json['rating'].toDouble(),
      totalReviews: json['total_reviews'],
      isApproved: json['is_approved'],
      createdAt: DateTime.parse(json['created_at']),
      nickname: json['nickname'],
      profileImage: json['profile_image'],
    );
  }
}
