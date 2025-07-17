import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../constants/api_constants.dart';
import '../../models/chat.dart';
import '../auth_service.dart';

class WebSocketService {
  static final WebSocketService _instance = WebSocketService._internal();
  factory WebSocketService() => _instance;
  WebSocketService._internal();

  WebSocketChannel? _channel;
  final Map<String, StreamController<ChatMessage>> _messageControllers = {};
  bool _isConnected = false;
  Timer? _reconnectTimer;
  Timer? _pingTimer;
  String? _currentToken;

  // 연결 상태 스트림
  final _connectionStateController = StreamController<bool>.broadcast();
  Stream<bool> get connectionState => _connectionStateController.stream;

  // WebSocket 연결
  Future<void> connect() async {
    if (_isConnected) {
      debugPrint('[WebSocket] Already connected');
      return;
    }

    try {
      // 토큰 가져오기
      _currentToken = await AuthService().getAccessToken();
      if (_currentToken == null) {
        debugPrint('[WebSocket] No access token available');
        return;
      }

      // WebSocket URL 생성
      final wsUrl = ApiConstants.wsUrl.replaceFirst('http', 'ws');
      final uri = Uri.parse('$wsUrl/ws/chat?token=$_currentToken');
      
      debugPrint('[WebSocket] Connecting to: ${uri.toString()}');

      // WebSocket 채널 생성
      _channel = WebSocketChannel.connect(uri);
      
      // 메시지 리스닝
      _channel!.stream.listen(
        _handleMessage,
        onError: _handleError,
        onDone: _handleDone,
      );

      _isConnected = true;
      _connectionStateController.add(true);
      
      // Ping 타이머 시작 (30초마다)
      _startPingTimer();
      
      debugPrint('[WebSocket] Connected successfully');
      debugPrint('[WebSocket] Waiting for connection confirmation...');
    } catch (e) {
      debugPrint('[WebSocket] Connection error: $e');
      _handleError(e);
    }
  }

  // 연결 해제
  void disconnect() {
    debugPrint('[WebSocket] Disconnecting...');
    
    _reconnectTimer?.cancel();
    _pingTimer?.cancel();
    
    if (_channel != null) {
      _channel!.sink.close();
      _channel = null;
    }
    
    _isConnected = false;
    _connectionStateController.add(false);
    
    // 모든 메시지 컨트롤러 닫기
    for (var controller in _messageControllers.values) {
      controller.close();
    }
    _messageControllers.clear();
  }

  // 메시지 전송
  void sendMessage(String roomId, Map<String, dynamic> message) {
    if (!_isConnected || _channel == null) {
      debugPrint('[WebSocket] Cannot send message: not connected');
      _attemptReconnect();
      return;
    }

    try {
      final data = {
        'action': 'send_message',
        'room_id': roomId,
        'message': message['message'],
      };
      
      _channel!.sink.add(jsonEncode(data));
      debugPrint('[WebSocket] Message sent to room $roomId');
    } catch (e) {
      debugPrint('[WebSocket] Error sending message: $e');
      _handleError(e);
    }
  }

  // 채팅방 참여
  void joinRoom(String roomId) {
    if (!_isConnected || _channel == null) {
      debugPrint('[WebSocket] Cannot join room: not connected');
      _attemptReconnect();
      return;
    }

    try {
      final data = {
        'action': 'join_room',
        'room_id': roomId,
      };
      
      _channel!.sink.add(jsonEncode(data));
      debugPrint('[WebSocket] Joined room: $roomId');
      
      // 해당 방의 메시지 스트림 컨트롤러 생성
      if (!_messageControllers.containsKey(roomId)) {
        _messageControllers[roomId] = StreamController<ChatMessage>.broadcast();
      }
    } catch (e) {
      debugPrint('[WebSocket] Error joining room: $e');
    }
  }

  // 채팅방 나가기
  void leaveRoom(String roomId) {
    if (!_isConnected || _channel == null) {
      return;
    }

    try {
      final data = {
        'action': 'leave_room',
        'room_id': roomId,
      };
      
      _channel!.sink.add(jsonEncode(data));
      debugPrint('[WebSocket] Left room: $roomId');
      
      // 메시지 스트림 컨트롤러 제거
      _messageControllers[roomId]?.close();
      _messageControllers.remove(roomId);
    } catch (e) {
      debugPrint('[WebSocket] Error leaving room: $e');
    }
  }

  // 특정 채팅방의 메시지 스트림 가져오기
  Stream<ChatMessage>? getMessageStream(String roomId) {
    return _messageControllers[roomId]?.stream;
  }

  // 메시지 처리
  void _handleMessage(dynamic message) {
    try {
      debugPrint('[WebSocket] Raw message received: $message');
      final data = jsonDecode(message);
      debugPrint('[WebSocket] Parsed message: $data');
      
      switch (data['type']) {
        case 'connection':
          debugPrint('[WebSocket] Connection confirmed: ${data['message']}');
          break;
        case 'message':
          debugPrint('[WebSocket] Chat message received');
          _handleChatMessage(data);
          break;
        case 'room_joined':
          debugPrint('[WebSocket] Room joined: ${data['room_id']}');
          break;
        case 'room_left':
          debugPrint('[WebSocket] Room left: ${data['room_id']}');
          break;
        case 'pong':
          debugPrint('[WebSocket] Pong received');
          break;
        case 'error':
          debugPrint('[WebSocket] Server error: ${data['message']}');
          break;
        default:
          debugPrint('[WebSocket] Unknown message type: ${data['type']}');
      }
    } catch (e) {
      debugPrint('[WebSocket] Error handling message: $e');
      debugPrint('[WebSocket] Message was: $message');
    }
  }

  // 채팅 메시지 처리
  void _handleChatMessage(Map<String, dynamic> data) {
    try {
      debugPrint('[WebSocket] Processing chat message: $data');
      
      final roomId = data['room_id'];
      if (roomId == null) {
        debugPrint('[WebSocket] No room_id in message');
        return;
      }
      
      final messageData = data['data'];
      if (messageData == null) {
        debugPrint('[WebSocket] No message data');
        return;
      }
      
      debugPrint('[WebSocket] Creating ChatMessage for room: $roomId');
      
      // ChatMessage 객체 생성
      final chatMessage = ChatMessage(
        id: messageData['id'] ?? '',
        chatRoomId: roomId,
        matchingRequestId: messageData['matching_request_id'] ?? '',
        senderId: messageData['sender_id'] ?? '',
        receiverId: messageData['receiver_id'] ?? '',
        message: messageData['message'] ?? '',
        isRead: messageData['is_read'] ?? false,
        createdAt: messageData['created_at'] != null 
            ? DateTime.parse(messageData['created_at'])
            : DateTime.now(),
        senderNickname: messageData['sender_nickname'] ?? '',
        senderProfileImage: messageData['sender_profile_image'],
      );
      
      debugPrint('[WebSocket] ChatMessage created: ${chatMessage.message}');
      
      // 해당 방의 스트림에 메시지 추가
      if (_messageControllers.containsKey(roomId)) {
        debugPrint('[WebSocket] Adding message to stream for room: $roomId');
        _messageControllers[roomId]!.add(chatMessage);
        debugPrint('[WebSocket] Message added to stream successfully');
      } else {
        debugPrint('[WebSocket] No message controller for room: $roomId');
        debugPrint('[WebSocket] Available rooms: ${_messageControllers.keys.toList()}');
      }
    } catch (e) {
      debugPrint('[WebSocket] Error handling chat message: $e');
    }
  }

  // 에러 처리
  void _handleError(dynamic error) {
    debugPrint('[WebSocket] Error: $error');
    _isConnected = false;
    _connectionStateController.add(false);
    _attemptReconnect();
  }

  // 연결 종료 처리
  void _handleDone() {
    debugPrint('[WebSocket] Connection closed');
    _isConnected = false;
    _connectionStateController.add(false);
    _attemptReconnect();
  }

  // 재연결 시도
  void _attemptReconnect() {
    _reconnectTimer?.cancel();
    
    if (_currentToken == null) {
      debugPrint('[WebSocket] Cannot reconnect: no token');
      return;
    }
    
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      debugPrint('[WebSocket] Attempting to reconnect...');
      connect();
    });
  }

  // Ping 타이머 시작
  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_isConnected && _channel != null) {
        try {
          _channel!.sink.add(jsonEncode({'action': 'ping'}));
        } catch (e) {
          debugPrint('[WebSocket] Error sending ping: $e');
        }
      }
    });
  }

  // 리소스 정리
  void dispose() {
    disconnect();
    _connectionStateController.close();
  }
}
