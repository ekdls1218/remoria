import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/matching_provider.dart';
import '../providers/auth_provider.dart';
import '../models/matching.dart';
import 'chat_room_screen.dart';

class GuideMatchingScreen extends StatefulWidget {
  const GuideMatchingScreen({super.key});

  @override
  State<GuideMatchingScreen> createState() => _GuideMatchingScreenState();
}

class _GuideMatchingScreenState extends State<GuideMatchingScreen> {
  @override
  void initState() {
    super.initState();
    // 가이드 상태 확인 후 매칭 요청 로드
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authProvider = context.read<AuthProvider>();
      final matchingProvider = context.read<MatchingProvider>();
      
      if (authProvider.user != null) {
        print('[GuideMatchingScreen] Checking guide status for user: ${authProvider.user!.id}');
        await matchingProvider.checkGuideStatus(authProvider.user!.id);
        print('[GuideMatchingScreen] Is guide: ${matchingProvider.isGuide}');
        print('[GuideMatchingScreen] Guide ID: ${matchingProvider.currentUserGuide?.id}');
      }
      
      await _loadMatchingRequests();
    });
  }

  Future<void> _loadMatchingRequests() async {
    await context.read<MatchingProvider>().loadMatchingRequests();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('받은 매칭 요청'),
      ),
      body: Consumer<MatchingProvider>(
        builder: (context, matchingProvider, child) {
          if (matchingProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final requests = matchingProvider.guideRequests;

          if (requests.isEmpty) {
            return const Center(
              child: Text(
                '받은 매칭 요청이 없습니다.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadMatchingRequests,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              itemBuilder: (context, index) {
                final request = requests[index];
                return GestureDetector(
                  onLongPress: () {
                    if (request.status == MatchingStatus.accepted) {
                      _showDeleteDialog(context, request);
                    }
                  },
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: InkWell(
                      onTap: () {
                        if (request.status == MatchingStatus.accepted) {
                          _navigateToChat(request);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 사용자 정보
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: Colors.grey[300],
                                  backgroundImage: request.userProfileImage != null
                                      ? NetworkImage(request.userProfileImage!)
                                      : null,
                                  child: request.userProfileImage == null
                                      ? Text(request.userNickname.substring(0, 1))
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        request.userNickname,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        _getMatchingTypeText(request.matchingType),
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _buildStatusChip(request.status),
                              ],
                            ),
                            
                            if (request.storyTitle != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.play_circle_outline, size: 16),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        request.storyTitle!,
                                        style: const TextStyle(fontSize: 14),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            
                            if (request.message != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                '메시지: ${request.message}',
                                style: TextStyle(
                                  color: Colors.grey[700],
                                  fontSize: 14,
                                ),
                              ),
                            ],
                            
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                                const SizedBox(width: 4),
                                Text(
                                  '${request.requestedDate.year}년 ${request.requestedDate.month}월 ${request.requestedDate.day}일',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                                if (request.requestedTime != null) ...[
                                  const SizedBox(width: 8),
                                  Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    request.requestedTime!,
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            
                            // 대기중인 요청에 대한 수락/거절 버튼
                            if (request.status == MatchingStatus.pending) ...[
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _rejectRequest(request.id),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                      ),
                                      child: const Text('거절'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _acceptRequest(request.id),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                      child: const Text('수락'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            
                            // 수락된 요청에 대한 채팅 버튼
                            if (request.status == MatchingStatus.accepted) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () => _navigateToChat(request),
                                  icon: const Icon(Icons.chat),
                                  label: const Text('채팅하기'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _navigateToChat(MatchingRequest request) async {
    if (request.chatRoomId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatRoomScreen(
            roomId: request.chatRoomId!,
          ),
        ),
      );
    } else {
      // 채팅방 ID가 없는 경우 채팅방 목록에서 찾기
      print('[GuideMatchingScreen] No chat room ID, trying to find from chat rooms');
      await context.read<MatchingProvider>().loadChatRooms();
      final chatRooms = context.read<MatchingProvider>().chatRooms;
      
      // 현재 사용자(가이드)와 요청자 간의 채팅방 찾기
      try {
        final chatRoom = chatRooms.firstWhere(
          (room) => room.userId == request.userId,
        );
        
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatRoomScreen(
                roomId: chatRoom.id,
              ),
            ),
          );
        }
      } catch (e) {
        print('[GuideMatchingScreen] Chat room not found: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('채팅방을 찾을 수 없습니다. 페이지를 새로고침해주세요.'),
              backgroundColor: Colors.red,
            ),
          );
          // 페이지 새로고침
          await _loadMatchingRequests();
        }
      }
    }
  }

  void _showDeleteDialog(BuildContext parentContext, MatchingRequest request) {
    // Provider를 미리 가져오기
    final matchingProvider = Provider.of<MatchingProvider>(parentContext, listen: false);
    
    showModalBottomSheet(
      context: parentContext,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (bottomSheetContext) => GestureDetector(
        onTap: () => Navigator.pop(bottomSheetContext),
        child: Container(
          color: Colors.transparent,
          child: GestureDetector(
            onTap: () {}, // 내부 터치 이벤트 차단
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(top: 12, bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.block, color: Colors.red),
                      title: const Text('매칭 끊기'),
                      subtitle: Text(
                        '매칭을 종료하고 채팅방을 삭제합니다.',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                      onTap: () async {
                        Navigator.pop(bottomSheetContext);
                        
                        final confirmed = await showDialog<bool>(
                          context: parentContext,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('매칭 끊기'),
                            content: const Text('이 매칭을 종료하시겠습니까?\n모든 채팅 내용이 삭제됩니다.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext, false),
                                child: const Text('취소'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext, true),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                                child: const Text('매칭 끊기'),
                              ),
                            ],
                          ),
                        );
                        
                        if (confirmed == true) {
                          try {
                            final success = await matchingProvider.deleteMatchingRequest(request.id);
                            
                            if (!parentContext.mounted) return;
                            
                            if (success) {
                              ScaffoldMessenger.of(parentContext).showSnackBar(
                                const SnackBar(
                                  content: Text('매칭이 종료되고 채팅방이 삭제되었습니다.'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              // 매칭 요청 목록 새로고침
                              await _loadMatchingRequests();
                            } else {
                              ScaffoldMessenger.of(parentContext).showSnackBar(
                                const SnackBar(
                                  content: Text('매칭 종료에 실패했습니다.'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } catch (e) {
                            print('[GuideMatchingScreen] Error deleting matching request: $e');
                            if (!parentContext.mounted) return;
                            
                            ScaffoldMessenger.of(parentContext).showSnackBar(
                              SnackBar(
                                content: Text('오류가 발생했습니다: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _acceptRequest(String requestId) async {
    try {
      final matchingProvider = context.read<MatchingProvider>();
      final chatRoomId = await matchingProvider.updateMatchingStatus(
        requestId,
        MatchingStatus.accepted,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('매칭 요청을 수락했습니다.'),
            backgroundColor: Colors.green,
          ),
        );
        
        // 채팅방이 생성되었으면 바로 이동
        if (chatRoomId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatRoomScreen(roomId: chatRoomId),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('오류가 발생했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _rejectRequest(String requestId) async {
    try {
      await context.read<MatchingProvider>().updateMatchingStatus(
        requestId,
        MatchingStatus.rejected,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('매칭 요청을 거절했습니다.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('오류가 발생했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildStatusChip(MatchingStatus status) {
    Color color;
    String text;
    
    switch (status) {
      case MatchingStatus.pending:
        color = Colors.orange;
        text = '대기중';
        break;
      case MatchingStatus.accepted:
        color = Colors.green;
        text = '수락됨';
        break;
      case MatchingStatus.rejected:
        color = Colors.red;
        text = '거절됨';
        break;
      case MatchingStatus.completed:
        color = Colors.blue;
        text = '완료';
        break;
      case MatchingStatus.cancelled:
        color = Colors.grey;
        text = '취소됨';
        break;
    }
    
    return Chip(
      label: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
        ),
      ),
      backgroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }

  String _getMatchingTypeText(MatchingType type) {
    switch (type) {
      case MatchingType.online_chat:
        return '온라인 채팅';
      case MatchingType.guide_tour:
        return '가이드 투어';
      case MatchingType.home_visit:
        return '홈 비지트';
    }
  }
}
