import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/story.dart';
import '../providers/auth_provider.dart';
import '../providers/story_provider.dart';
import '/screens/matching_screen.dart';
import '/screens/comments_screen.dart';

class StoryViewer extends StatefulWidget {
  final Story story;

  const StoryViewer({
    super.key,
    required this.story,
  });

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> {
  bool _showComments = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 배경 미디어
        _buildMediaContent(),
        
        // 그라데이션 오버레이
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withOpacity(0.3),
                Colors.black.withOpacity(0.7),
              ],
              stops: const [0.5, 0.8, 1.0],
            ),
          ),
        ),
        
        // 컨텐츠
        SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(), // 상단 공간
              
              // 하단 정보 및 액션
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // 스토리 정보
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 작성자 정보
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundImage: widget.story.authorProfileImage != null
                                    ? NetworkImage(widget.story.authorProfileImage!)
                                    : null,
                                child: widget.story.authorProfileImage == null
                                    ? Text(widget.story.authorNickname[0])
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.story.authorNickname,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (widget.story.regionName != null)
                                      Text(
                                        widget.story.regionName!,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          // 제목 및 내용
                          Text(
                            widget.story.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (widget.story.content != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              widget.story.content!,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          if (widget.story.category != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '#${widget.story.category}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          
                          // 액션 버튼들
                          Row(
                            children: [
                              // 좋아요
                              _ActionButton(
                                icon: widget.story.isLiked
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                label: '${widget.story.likeCount}',
                                color: widget.story.isLiked ? Colors.red : null,
                                onTap: () async {
                                  final authProvider = context.read<AuthProvider>();
                                  if (!authProvider.isAuthenticated) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('로그인이 필요합니다'),
                                      ),
                                    );
                                    return;
                                  }
                                  
                                  await context.read<StoryProvider>()
                                      .toggleLike(widget.story.id);
                                },
                              ),
                              const SizedBox(width: 16),
                              
                              // 댓글
                              _ActionButton(
                                icon: Icons.comment_outlined,
                                label: '${widget.story.commentsCount}',
                                onTap: () {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (context) => CommentsScreen(
                                      storyId: widget.story.id,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 16),
                              
                              // 공유
                              _ActionButton(
                                icon: Icons.share_outlined,
                                label: '공유',
                                onTap: () {
                                  // TODO: 공유 기능 구현
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    // 매칭 버튼
                    if (widget.story.guideId != null) ...[
                      const SizedBox(width: 16),
                      Column(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).primaryColor,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.chat_bubble),
                              color: Colors.white,
                              iconSize: 28,
                              onPressed: () {
                                final authProvider = context.read<AuthProvider>();
                                if (!authProvider.isAuthenticated) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('로그인이 필요합니다'),
                                    ),
                                  );
                                  return;
                                }
                                
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => MatchingScreen(
                                      guideId: widget.story.guideId!,
                                      storyId: widget.story.id,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            '매칭',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildMediaContent() {
    switch (widget.story.mediaType) {
      case MediaType.image:
        return Image.network(
          widget.story.mediaUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: Colors.grey[900],
              child: const Center(
                child: Icon(
                  Icons.broken_image,
                  color: Colors.white54,
                  size: 64,
                ),
              ),
            );
          },
        );
      case MediaType.video:
        // TODO: 비디오 플레이어 구현
        return Container(
          color: Colors.grey[900],
          child: const Center(
            child: Icon(
              Icons.play_circle_outline,
              color: Colors.white54,
              size: 64,
            ),
          ),
        );
      default:
        return Container(
          color: Colors.grey[900],
          child: const Center(
            child: Icon(
              Icons.image,
              color: Colors.white54,
              size: 64,
            ),
          ),
        );
    }
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            icon,
            color: color ?? Colors.white,
            size: 24,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color ?? Colors.white,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
