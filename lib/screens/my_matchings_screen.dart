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
  String _chatType = 'all';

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
      body: Consumer<MatchingProvider>(
        builder: (context, matchingProvider, child) {
          if (matchingProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final requests = matchingProvider.matchingRequests;

          return RefreshIndicator(
            onRefresh: _loadMatchingRequests,
            child: ListView.builder(
              // padding: const EdgeInsets.all(16),
              itemCount: 1 + (requests.isEmpty ? 1 : requests.length),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8), // ✅ 헤더 패딩
                    child: _buildChatTypeSelection(),
                  );
                }

                // 빈 상태 UI
                if (requests.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: Center(
                      child: Text(
                        '신청한 매칭이 없습니다.',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ),
                  );
                }

                final request = requests[index - 1];
                final isLast = index == requests.length;

                return GestureDetector(
                  onLongPress: () => _showDeleteDialog(context, request),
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
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        bottom: BorderSide(
                          color: requests.length > 1 && !isLast ? Colors.transparent : const Color(0xFFEAEAEA),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Column(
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
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      request.guideNickname,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(width: 60),
                                    _buildStatusChip(request.status),
                                  ],
                                ),
                              ),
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
                        ],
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

  Widget _buildChatTypeSelection() {
    final options = const [
      ['all', '전체'], ['guide', '가이드'], ['user', '여행자']
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 8,
        children: options.map((o) {
          final id = o[0]!; final label = o[1]!;
          final selected = _chatType == id;
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => setState(() => _chatType = id),
            shape: const StadiumBorder(),
            side: BorderSide(
              color: Color(0xFFFE7B29),
              width: 1,
            ),
            selectedColor: Color(0xFFFE7B29),
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
                color: selected? Colors.white : Color(0xFF767676)
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStatusChip(MatchingStatus status) {
    Color color;
    Color text_color;
    String text;
    
    switch (status) {
      case MatchingStatus.pending:
        color = Colors.white;
        text_color = Colors.black;
        text = '대기중';
        break;
      case MatchingStatus.accepted:
        color = Color(0xFFFE7B29);
        text_color = Colors.white;
        text = '수락됨';
        break;
      case MatchingStatus.rejected:
        color = Colors.red;
        text_color = Colors.white;
        text = '거절됨';
        break;
      case MatchingStatus.completed:
        color = Color(0xFFFE7B29);
        text_color = Colors.white;
        text = '완료';
        break;
      case MatchingStatus.cancelled:
        color = Color(0xFFFE7B29);
        text_color = Colors.white;
        text = '취소됨';
        break;
    }
    
    return Chip(
      label: Text(
        text,
        style: TextStyle(
          color: text_color,
          fontSize: 12,
        ),
      ),
      backgroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      elevation: 0,
      shape: const StadiumBorder(
        side: BorderSide(
          color: Color(0xFFFE7B29),
          width: 0,
        ),
      ),
    );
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
