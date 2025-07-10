import 'package:story_book/models/user.dart';

class ChatRoom {
  final String id;
  final String userId;
  final String guideId;
  final String? matchingRequestId;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final bool isActive;
  final DateTime createdAt;
  
  // 추가 정보
  final String userNickname;
  final String? userProfileImage;
  final String guideNickname;
  final String? guideProfileImage;
  final int unreadCount;

  ChatRoom({
    required this.id,
    required this.userId,
    required this.guideId,
    this.matchingRequestId,
    this.lastMessage,
    this.lastMessageAt,
    required this.isActive,
    required this.createdAt,
    required this.userNickname,
    this.userProfileImage,
    required this.guideNickname,
    this.guideProfileImage,
    this.unreadCount = 0,
  });

  factory ChatRoom.fromJson(Map<String, dynamic> json) {
    return ChatRoom(
      id: json['id'],
      userId: json['user_id'],
      guideId: json['guide_id'],
      matchingRequestId: json['matching_request_id'],
      lastMessage: json['last_message'],
      lastMessageAt: json['last_message_at'] != null 
          ? DateTime.parse(json['last_message_at'])
          : null,
      isActive: json['is_active'],
      createdAt: DateTime.parse(json['created_at']),
      userNickname: json['user_nickname'],
      userProfileImage: json['user_profile_image'],
      guideNickname: json['guide_nickname'],
      guideProfileImage: json['guide_profile_image'],
      unreadCount: json['unread_count'] ?? 0,
    );
  }
}

class ChatMessage {
  final String id;
  final String? chatRoomId;
  final String matchingRequestId;
  final String senderId;
  final String receiverId;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  
  // 추가 정보
  final String senderNickname;
  final String? senderProfileImage;

  ChatMessage({
    required this.id,
    this.chatRoomId,
    required this.matchingRequestId,
    required this.senderId,
    required this.receiverId,
    required this.message,
    required this.isRead,
    required this.createdAt,
    required this.senderNickname,
    this.senderProfileImage,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'],
      chatRoomId: json['chat_room_id'],
      matchingRequestId: json['matching_request_id'],
      senderId: json['sender_id'],
      receiverId: json['receiver_id'],
      message: json['message'],
      isRead: json['is_read'],
      createdAt: DateTime.parse(json['created_at']),
      senderNickname: json['sender_nickname'],
      senderProfileImage: json['sender_profile_image'],
    );
  }
}
