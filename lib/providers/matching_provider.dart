import 'dart:async';
import 'package:flutter/material.dart';
import 'package:story_book/models/matching.dart';
import 'package:story_book/models/chat.dart';
import 'package:story_book/services/matching_service.dart';
import 'package:story_book/services/websocket/websocket_service.dart';

class MatchingProvider extends ChangeNotifier {
  Guide? _currentUserGuide;
  List<MatchingRequest> _matchingRequests = [];
  List<MatchingRequest> _guideRequests = [];
  List<ChatRoom> _chatRooms = [];
  Map<String, List<ChatMessage>> _chatMessages = {};
  Map<String, StreamSubscription<ChatMessage>> _messageSubscriptions = {};
  bool _isLoading = false;
  final WebSocketService _webSocketService = WebSocketService();

  Guide? get currentUserGuide => _currentUserGuide;
  List<MatchingRequest> get matchingRequests => _matchingRequests;
  List<MatchingRequest> get guideRequests => _guideRequests;
  List<ChatRoom> get chatRooms => _chatRooms;
  bool get isLoading => _isLoading;
  bool get isGuide => _currentUserGuide != null;

  // 현재 사용자의 가이드 정보 확인
  Future<void> checkGuideStatus(String userId) async {
    try {
      print('[MatchingProvider] Checking guide status for user: $userId');
      _currentUserGuide = await MatchingService.checkIfGuide(userId);
      print('[MatchingProvider] Guide status result: ${_currentUserGuide?.id}');
      
      // 가이드인 경우 가이드 요청 목록도 로드
      if (_currentUserGuide != null) {
        print('[MatchingProvider] User is a guide, loading matching requests');
        await loadMatchingRequests();
      }
      notifyListeners();
    } catch (e) {
      print('[MatchingProvider] Error checking guide status: $e');
    }
  }

  // 가이드 신청
  Future<bool> applyForGuide(String bio) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      _currentUserGuide = await MatchingService.applyForGuide(bio);
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // 매칭 요청 생성
  Future<String?> createMatchingRequest({
    required String guideId,
    String? storyId,
    required MatchingType matchingType,
    required DateTime requestedDate,
    String? requestedTime,
    String? message,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      final result = await MatchingService.createMatchingRequest(
        guideId: guideId,
        storyId: storyId,
        matchingType: matchingType,
        requestedDate: requestedDate,
        requestedTime: requestedTime,
        message: message,
      );
      
      // 매칭 요청 목록 새로고침
      await loadMatchingRequests();
      
      _isLoading = false;
      notifyListeners();
      
      // 채팅방 ID 반환 (online_chat의 경우)
      return result['chat_room_id'];
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      throw e;
    }
  }

  // 매칭 요청 목록 로드
  Future<void> loadMatchingRequests() async {
    try {
      _isLoading = true;
      notifyListeners();
      
      print('[MatchingProvider] Loading matching requests...');
      print('[MatchingProvider] Current guide: ${_currentUserGuide?.id}');
      
      // 사용자로서의 요청
      final allRequests = await MatchingService.getMatchingRequests(asGuide: false);
      // cancelled 상태가 아닌 요청만 필터링
      _matchingRequests = allRequests.where((req) => req.status != MatchingStatus.cancelled).toList();
      print('[MatchingProvider] User requests: ${_matchingRequests.length}');
      
      // 가이드로서의 요청 (가이드인 경우)
      if (_currentUserGuide != null) {
        print('[MatchingProvider] Loading guide requests...');
        final allGuideRequests = await MatchingService.getMatchingRequests(asGuide: true);
        // cancelled 상태가 아닌 요청만 필터링
        _guideRequests = allGuideRequests.where((req) => req.status != MatchingStatus.cancelled).toList();
        print('[MatchingProvider] Guide requests: ${_guideRequests.length}');
      }
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('[MatchingProvider] Error loading matching requests: $e');
    }
  }

  // 매칭 요청 상태 업데이트
  Future<String?> updateMatchingStatus(String requestId, MatchingStatus status) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      print('[MatchingProvider] Updating matching status: $requestId to $status');
      final result = await MatchingService.updateMatchingStatus(requestId, status);
      print('[MatchingProvider] Update result: $result');
      
      // 매칭 요청 목록 새로고침
      await loadMatchingRequests();
      
      _isLoading = false;
      notifyListeners();
      
      // 채팅방 ID 반환 (수락된 경우)
      final chatRoomId = result['chat_room_id'];
      print('[MatchingProvider] Chat room ID: $chatRoomId');
      return chatRoomId;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('[MatchingProvider] Error updating matching status: $e');
      throw e;
    }
  }

  // 채팅방 목록 로드
  Future<void> loadChatRooms() async {
    try {
      _isLoading = true;
      notifyListeners();
      
      final allChatRooms = await MatchingService.getChatRooms();
      // 활성화된 채팅방만 필터링
      _chatRooms = allChatRooms.where((room) => room.isActive).toList();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('Error loading chat rooms: $e');
    }
  }

  // 채팅 메시지 로드
  Future<void> loadChatMessages(String roomId) async {
    try {
      final messages = await MatchingService.getChatMessages(roomId);
      _chatMessages[roomId] = messages;
      
      // WebSocket 연결 및 채팅방 참여
      await _webSocketService.connect();
      _webSocketService.joinRoom(roomId);
      
      // 실시간 메시지 구독
      _subscribeToMessages(roomId);
      
      notifyListeners();
    } catch (e) {
      print('Error loading chat messages: $e');
    }
  }
  
  // 실시간 메시지 구독
  void _subscribeToMessages(String roomId) {
    // 기존 구독 취소
    _messageSubscriptions[roomId]?.cancel();
    
    // 새 메시지 스트림 구독
    final stream = _webSocketService.getMessageStream(roomId);
    if (stream != null) {
      _messageSubscriptions[roomId] = stream.listen((message) {
        // 새 메시지를 목록에 추가
        if (_chatMessages[roomId] == null) {
          _chatMessages[roomId] = [];
        }
        
        // 중복 체크 (같은 ID의 메시지가 이미 있는지)
        final exists = _chatMessages[roomId]!.any((msg) => msg.id == message.id);
        if (!exists) {
          _chatMessages[roomId]!.add(message);
          notifyListeners();
        }
      });
    }
  }
  
  // 채팅방 나가기
  void leaveChatRoom(String roomId) {
    _webSocketService.leaveRoom(roomId);
    _messageSubscriptions[roomId]?.cancel();
    _messageSubscriptions.remove(roomId);
  }

  // 메시지 전송
  Future<void> sendMessage(String roomId, String message) async {
    try {
      // API 호출로 메시지 전송 (서버에 저장)
      final newMessage = await MatchingService.sendMessage(roomId, message);
      
      // 메시지가 성공적으로 전송되면 로컬 목록에 추가
      if (_chatMessages[roomId] == null) {
        _chatMessages[roomId] = [];
      }
      
      // 중복 체크 후 추가
      final exists = _chatMessages[roomId]!.any((msg) => msg.id == newMessage.id);
      if (!exists) {
        _chatMessages[roomId]!.add(newMessage);
        notifyListeners();
      }
      
      // 채팅방 목록 업데이트 (마지막 메시지 표시용)
      final roomIndex = _chatRooms.indexWhere((room) => room.id == roomId);
      if (roomIndex != -1) {
        await loadChatRooms();
      }
    } catch (e) {
      throw e;
    }
  }

  // 특정 채팅방의 메시지 가져오기
  List<ChatMessage> getChatMessagesForRoom(String roomId) {
    return _chatMessages[roomId] ?? [];
  }

  // 특정 매칭 요청 가져오기
  MatchingRequest? getMatchingRequest(String requestId) {
    try {
      return _matchingRequests.firstWhere((req) => req.id == requestId);
    } catch (e) {
      try {
        return _guideRequests.firstWhere((req) => req.id == requestId);
      } catch (e) {
        return null;
      }
    }
  }

  // 매칭 요청 삭제
  Future<bool> deleteMatchingRequest(String requestId) async {
    try {
      print('[MatchingProvider] Starting deleteMatchingRequest: $requestId');
      
      // 먼저 해당 매칭 요청 찾기 (서버 호출 전에)
      MatchingRequest? matchingRequest;
      try {
        matchingRequest = _matchingRequests.firstWhere((req) => req.id == requestId);
        print('[MatchingProvider] Found in user requests');
      } catch (e) {
        try {
          matchingRequest = _guideRequests.firstWhere((req) => req.id == requestId);
          print('[MatchingProvider] Found in guide requests');
        } catch (e) {
          print('[MatchingProvider] Matching request not found in local lists');
        }
      }
      
      print('[MatchingProvider] Calling service to delete...');
      final success = await MatchingService.deleteMatchingRequest(requestId);
      print('[MatchingProvider] Delete service result: $success');
      
      if (success) {
        // 목록에서 즉시 제거
        _matchingRequests.removeWhere((req) => req.id == requestId);
        _guideRequests.removeWhere((req) => req.id == requestId);
        print('[MatchingProvider] Removed from local lists');
        
        // 해당 채팅방과 메시지도 즉시 제거
        if (matchingRequest != null && matchingRequest.chatRoomId != null) {
          final chatRoomId = matchingRequest.chatRoomId!;
          _chatMessages.remove(chatRoomId);
          _chatRooms.removeWhere((room) => room.id == chatRoomId);
          print('[MatchingProvider] Removed chat room: $chatRoomId');
        }
        
        notifyListeners();
        print('[MatchingProvider] Notified listeners');
      }
      
      return success;
    } catch (e) {
      print('[MatchingProvider] Error deleting matching request: $e');
      return false;
    }
  }

  // Provider 초기화
  void clear() {
    _currentUserGuide = null;
    _matchingRequests = [];
    _guideRequests = [];
    _chatRooms = [];
    _chatMessages = {};
    
    // WebSocket 구독 정리
    for (var subscription in _messageSubscriptions.values) {
      subscription.cancel();
    }
    _messageSubscriptions.clear();
    
    // WebSocket 연결 해제
    _webSocketService.disconnect();
    
    _isLoading = false;
    notifyListeners();
  }
  
  @override
  void dispose() {
    clear();
    super.dispose();
  }
}
