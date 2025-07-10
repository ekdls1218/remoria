import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/matching_provider.dart';
import '../models/matching.dart';
import 'chat_room_screen.dart';

class MyMatchingsScreen extends StatefulWidget {
  const MyMatchingsScreen({super.key});

  @override
  State<MyMatchingsScreen> createState() => _MyMatchingsScreenState();
}

class _MyMatchingsScreenState extends State<MyMatchingsScreen> {
  @override
  void initState() {
    super.initState();
    _loadMatchingRequests();
  }

  Future<void> _loadMatchingRequests() async {
    await context.read<MatchingProvider>().loadMatchingRequests();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('내 매칭'),
      ),
      body: Consumer<MatchingProvider>(
        builder: (context, matchingProvider, child) {
          if (matchingProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final requests = matchingProvider.matchingRequests;

          if (requests.isEmpty) {
            return const Center(
              child: Text(
                '신청한 매칭이 없습니다.',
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
                  onLongPress: () => _showDeleteDialog(context, request),
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: InkWell(
                      onTap: () {
                        if (request.status == MatchingStatus.accepted && request.chatRoomId != null) {
                          // 채팅방으로 이동
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatRoomScreen(
                                roomId: request.chatRoomId!,
                              ),
                            ),
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 가이드 정보
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: Colors.grey[300],
                                  backgroundImage: request.guideProfileImage != null
                                      ? NetworkImage(request.guideProfileImage!)
                                      : null,
                                  child: request.guideProfileImage == null
                                      ? Text(request.guideNickname.substring(0, 1))
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        request.guideNickname,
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
                            
                            if (request.status == MatchingStatus.accepted) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    if (request.chatRoomId != null) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => ChatRoomScreen(
                                            roomId: request.chatRoomId!,
                                          ),
                                        ),
                                      );
                                    }
                                  },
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
                        '매칭을 취소하고 채팅방을 종료합니다.',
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
                            } else {
                              ScaffoldMessenger.of(parentContext).showSnackBar(
                                const SnackBar(
                                  content: Text('매칭 종료에 실패했습니다.'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } catch (e) {
                            print('Error deleting matching request: $e');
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
}
