import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/matching_provider.dart';
import '../models/chat.dart';
import '../services/matching_service.dart';

class ChatRoomScreen extends StatefulWidget {
  final String roomId;

  const ChatRoomScreen({
    super.key,
    required this.roomId,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isLoading = true;
  ChatRoom? _chatRoom;

  @override
  void initState() {
    super.initState();
    _loadChatRoom();
    _loadMessages();
  }

  @override
  void dispose() {
    // 채팅방 나가기
    context.read<MatchingProvider>().leaveChatRoom(widget.roomId);
    
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadChatRoom() async {
    try {
      final room = await MatchingService.getChatRoom(widget.roomId);
      setState(() {
        _chatRoom = room;
      });
    } catch (e) {
      // 채팅방을 찾을 수 없는 경우 (삭제됨)
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('채팅방 없음'),
            content: const Text('채팅방이 삭제되었거나 존재하지 않습니다.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(); // 다이얼로그 닫기
                  Navigator.of(context).pop(); // 채팅방 화면 닫기
                },
                child: const Text('확인'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _loadMessages() async {
    setState(() => _isLoading = true);
    
    try {
      await context.read<MatchingProvider>().loadChatMessages(widget.roomId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('메시지를 불러올 수 없습니다: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    _messageController.clear();
    
    try {
      await context.read<MatchingProvider>().sendMessage(widget.roomId, message);
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        // 채팅방이 삭제된 경우
        if (e.toString().contains('404') || e.toString().contains('not found')) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: const Text('채팅방 없음'),
              content: const Text('채팅방이 삭제되었습니다.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // 다이얼로그 닫기
                    Navigator.of(context).pop(); // 채팅방 화면 닫기
                  },
                  child: const Text('확인'),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('메시지 전송에 실패했습니다: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final currentUserId = authProvider.user?.id;

    return Scaffold(
      appBar: AppBar(
        title: _chatRoom != null
            ? Text(
                currentUserId == _chatRoom!.userId
                    ? _chatRoom!.guideNickname
                    : _chatRoom!.userNickname,
              )
            : const Text('채팅'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          // 메시지 목록
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : Consumer<MatchingProvider>(
                    builder: (context, matchingProvider, child) {
                      final messages = matchingProvider.getChatMessagesForRoom(widget.roomId);
                      
                      if (messages.isEmpty) {
                        return const Center(
                          child: Text(
                            '대화를 시작해보세요!',
                            style: TextStyle(color: Colors.grey),
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final isMyMessage = message.senderId == currentUserId;
                          
                          // 이전/다음 메시지 확인
                          final prevMessage = index > 0 ? messages[index - 1] : null;
                          final nextMessage = index < messages.length - 1 ? messages[index + 1] : null;
                          
                          // 같은 사람이 연속으로 보냈는지 확인
                          final isSameSenderAsPrev = prevMessage != null && 
                              prevMessage.senderId == message.senderId;
                          final isSameSenderAsNext = nextMessage != null && 
                              nextMessage.senderId == message.senderId;
                          
                          // 같은 시간대(2분 이내)인지 확인
                          final isSameTimeAsNext = nextMessage != null &&
                              nextMessage.senderId == message.senderId &&
                              nextMessage.createdAt.difference(message.createdAt).inMinutes < 2;
                          
                          // 날짜 구분선이 필요한지 확인
                          final showDateDivider = prevMessage == null ||
                              !_isSameDay(prevMessage.createdAt, message.createdAt);

                          return Column(
                            children: [
                              // 날짜 구분선
                              if (showDateDivider)
                                Container(
                                  margin: const EdgeInsets.symmetric(vertical: 16),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Divider(color: Colors.grey[300]),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        child: Text(
                                          _formatDate(message.createdAt),
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Divider(color: Colors.grey[300]),
                                      ),
                                    ],
                                  ),
                                ),
                              
                              // 메시지 본문
                              Container(
                                margin: EdgeInsets.only(
                                  bottom: isSameSenderAsNext ? 3 : 10,
                                  left: isMyMessage ? 60 : 0,
                                  right: isMyMessage ? 0 : 60,
                                ),
                                child: Column(
                                  crossAxisAlignment: isMyMessage
                                      ? CrossAxisAlignment.end
                                      : CrossAxisAlignment.start,
                                  children: [
                                    // 상대방 이름 (첫 메시지에만)
                                    if (!isMyMessage && !isSameSenderAsPrev)
                                      Padding(
                                        padding: const EdgeInsets.only(left: 12, bottom: 4),
                                        child: Text(
                                          message.senderNickname,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    
                                    // 메시지와 시간을 포함한 Row
                                    Row(
                                      mainAxisAlignment: isMyMessage
                                          ? MainAxisAlignment.end
                                          : MainAxisAlignment.start,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        // 시간 (내 메시지일 때 왼쪽에)
                                        if (isMyMessage && !isSameTimeAsNext) ...[
                                          Padding(
                                            padding: const EdgeInsets.only(right: 6, bottom: 2),
                                            child: Text(
                                              _formatTimeOnly(message.createdAt),
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                          ),
                                        ],
                                        
                                        // 메시지 버블
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isMyMessage
                                                  ? Theme.of(context).primaryColor
                                                  : Colors.grey[200],
                                              borderRadius: BorderRadius.only(
                                                topLeft: Radius.circular(
                                                  !isMyMessage && !isSameSenderAsPrev ? 4 : 18
                                                ),
                                                topRight: Radius.circular(
                                                  isMyMessage && !isSameSenderAsPrev ? 4 : 18
                                                ),
                                                bottomLeft: Radius.circular(18),
                                                bottomRight: Radius.circular(18),
                                              ),
                                            ),
                                            child: ConstrainedBox(
                                              constraints: BoxConstraints(
                                                maxWidth: MediaQuery.of(context).size.width * 0.7,
                                              ),
                                              child: Text(
                                                message.message,
                                                style: TextStyle(
                                                  color: isMyMessage
                                                      ? Colors.white
                                                      : Colors.black87,
                                                  fontSize: 15,
                                                  height: 1.3,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        
                                        // 시간 (상대방 메시지일 때 오른쪽에)
                                        if (!isMyMessage && !isSameTimeAsNext) ...[
                                          Padding(
                                            padding: const EdgeInsets.only(left: 6, bottom: 2),
                                            child: Text(
                                              _formatTimeOnly(message.createdAt),
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
          ),
          
          // 메시지 입력
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: '메시지를 입력하세요',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Theme.of(context).primaryColor,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 날짜 포맷팅
  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    
    if (date == today) {
      return '오늘';
    } else if (date == yesterday) {
      return '어제';
    } else if (date.year == today.year) {
      return DateFormat('M월 d일').format(dateTime);
    } else {
      return DateFormat('yyyy년 M월 d일').format(dateTime);
    }
  }
  
  // 시간만 포맷팅
  String _formatTimeOnly(DateTime dateTime) {
    return DateFormat('a h:mm', 'ko_KR').format(dateTime);
  }
  
  // 같은 날인지 확인
  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }
  
  // 같은 분인지 확인 (삭제 - 더 이상 사용하지 않음)
  // bool _isSameMinute(DateTime date1, DateTime date2) {
  //   return date1.year == date2.year &&
  //       date1.month == date2.month &&
  //       date1.day == date2.day &&
  //       date1.hour == date2.hour &&
  //       date1.minute == date2.minute;
  // }
}
