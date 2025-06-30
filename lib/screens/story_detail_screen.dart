import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../models/story.dart';

class StoryDetailScreen extends StatefulWidget {
  final List<Story> stories;
  final int initialIndex;

  const StoryDetailScreen({
    super.key,
    required this.stories,
    required this.initialIndex,
  });

  @override
  State<StoryDetailScreen> createState() => _StoryDetailScreenState();
}

class _StoryDetailScreenState extends State<StoryDetailScreen> {
  late PageController _pageController;
  late int _currentIndex;
  final Map<int, VideoPlayerController> _videoControllers = {};

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    
    // 전체화면 모드 설정
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    
    // 초기 비디오 로드
    _loadVideo(_currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (var controller in _videoControllers.values) {
      controller.dispose();
    }
    
    // 시스템 UI 복원
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    
    super.dispose();
  }

  void _loadVideo(int index) async {
    if (index < 0 || index >= widget.stories.length) return;
    
    final story = widget.stories[index];
    if (story.mediaType != MediaType.video || story.mediaUrl == null) return;
    
    if (!_videoControllers.containsKey(index)) {
      final controller = VideoPlayerController.network(story.mediaUrl!);
      _videoControllers[index] = controller;
      
      try {
        await controller.initialize();
        if (index == _currentIndex) {
          controller.play();
          controller.setLooping(true);
        }
        if (mounted) setState(() {});
      } catch (e) {
        debugPrint('Error loading video: $e');
      }
    }
  }

  void _onPageChanged(int index) {
    // 이전 비디오 정지
    _videoControllers[_currentIndex]?.pause();
    
    setState(() {
      _currentIndex = index;
    });
    
    // 새 비디오 재생
    _loadVideo(index);
    if (_videoControllers.containsKey(index)) {
      _videoControllers[index]!.play();
    }
    
    // 다음 비디오 미리 로드
    _loadVideo(index + 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 스토리 페이지 뷰
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            onPageChanged: _onPageChanged,
            itemCount: widget.stories.length,
            itemBuilder: (context, index) {
              return _StoryView(
                story: widget.stories[index],
                videoController: _videoControllers[index],
              );
            },
          ),
          
          // 닫기 버튼
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            right: 16,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.close,
                color: Colors.white,
                size: 28,
              ),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black26,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryView extends StatelessWidget {
  final Story story;
  final VideoPlayerController? videoController;

  const _StoryView({
    required this.story,
    this.videoController,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 미디어 콘텐츠
        if (story.mediaType == MediaType.video && videoController != null)
          Center(
            child: AspectRatio(
              aspectRatio: videoController!.value.aspectRatio,
              child: VideoPlayer(videoController!),
            ),
          )
        else if (story.mediaUrl != null)
          Image.network(
            story.mediaUrl!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: Colors.grey[900],
                child: const Center(
                  child: Icon(
                    Icons.broken_image,
                    color: Colors.grey,
                    size: 80,
                  ),
                ),
              );
            },
          )
        else
          Container(
            color: Colors.grey[900],
            child: const Center(
              child: Icon(
                Icons.image_not_supported,
                color: Colors.grey,
                size: 80,
              ),
            ),
          ),
        
        // 그라데이션 오버레이
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.3),
                Colors.transparent,
                Colors.transparent,
                Colors.black.withOpacity(0.7),
              ],
              stops: const [0.0, 0.2, 0.8, 1.0],
            ),
          ),
        ),
        
        // 스토리 정보
        Positioned(
          left: 16,
          right: 60,
          bottom: 80,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 제목
              Text(
                story.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      offset: Offset(0, 1),
                      blurRadius: 4,
                      color: Colors.black54,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              
              // 설명
              if (story.content != null)
                Text(
                  story.content!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.4,
                    shadows: [
                      Shadow(
                        offset: Offset(0, 1),
                        blurRadius: 4,
                        color: Colors.black54,
                      ),
                    ],
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 12),
              
              // 지역 및 작성자 정보
              Row(
                children: [
                  if (story.regionName != null) ...[
                    const Icon(
                      Icons.location_on,
                      color: Colors.white70,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      story.regionName!,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.white24,
                    child: Text(
                      story.authorNickname.substring(0, 1),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    story.authorNickname,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        // 액션 버튼들
        Positioned(
          right: 16,
          bottom: 120,
          child: Column(
            children: [
              // 좋아요
              _ActionButton(
                icon: Icons.favorite_border,
                label: story.likeCount.toString(),
                onTap: () {
                  // TODO: 좋아요 기능
                },
              ),
              const SizedBox(height: 20),
              
              // 댓글
              _ActionButton(
                icon: Icons.comment_outlined,
                label: story.commentsCount.toString(),
                onTap: () {
                  // TODO: 댓글 기능
                },
              ),
              const SizedBox(height: 20),
              
              // 공유
              _ActionButton(
                icon: Icons.share_outlined,
                label: '공유',
                onTap: () {
                  // TODO: 공유 기능
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 28,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
