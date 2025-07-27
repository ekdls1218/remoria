import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/story.dart';
import '../utils/network_image_helper.dart';
import '../providers/story_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/matching_provider.dart';
import '../models/matching.dart';
import '../services/matching_service.dart';
import 'comments_screen.dart';
import 'chat_room_screen.dart';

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
    
    // 초기 조회수 증가
    _incrementViewCount(_currentIndex);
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
    if (story.mediaType != MediaType.video || story.mediaUrl.isEmpty) return;
    
    if (!_videoControllers.containsKey(index)) {
      debugPrint('Loading video from URL: ${story.mediaUrl}');
      
      final controller = VideoPlayerController.network(
        story.mediaUrl,
        httpHeaders: {
          'Connection': 'keep-alive',
        },
      );
      _videoControllers[index] = controller;
      
      try {
        await controller.initialize();
        debugPrint('Video initialized successfully for index $index');
        
        if (index == _currentIndex) {
          await controller.play();
          controller.setLooping(true);
        }
        if (mounted) setState(() {});
      } catch (e) {
        debugPrint('Error loading video at index $index: $e');
        debugPrint('Video URL was: ${story.mediaUrl}');
        // 컸트롤러 제거
        _videoControllers.remove(index);
      }
    }
  }

  void _onPageChanged(int index) {
    // 이전 비디오 정지
    _videoControllers[_currentIndex]?.pause();
    
    setState(() {
      _currentIndex = index;
    });
    
    // 조회수 증가
    _incrementViewCount(index);
    
    // 새 비디오 재생
    _loadVideo(index);
    if (_videoControllers.containsKey(index)) {
      _videoControllers[index]!.play();
    }
    
    // 다음 비디오 미리 로드
    _loadVideo(index + 1);
  }
  
  void _incrementViewCount(int index) async {
    if (index < 0 || index >= widget.stories.length) return;
    
    final story = widget.stories[index];
    final storyProvider = Provider.of<StoryProvider>(context, listen: false);
    
    // 서버에 조회수 증가 요청
    await storyProvider.incrementViewCount(story.id);
  }

  void _showMoreOptions(BuildContext context, Story story) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final storyProvider = Provider.of<StoryProvider>(context, listen: false);
    
    // Provider에서 최신 상태의 스토리 가져오기
    final providerStory = storyProvider.stories.firstWhere(
      (s) => s.id == story.id,
      orElse: () => story,
    );
    
    // 현재 더보기 메뉴에 표시할 스토리
    final currentStory = widget.stories[_currentIndex].copyWith(
      isBookmarked: providerStory.isBookmarked,
    );
    widget.stories[_currentIndex] = currentStory;
    
    final isMyStory = authProvider.user?.id == currentStory.userId;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 드래그 핸들
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12, bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                
                // 신고하기
                if (!isMyStory)
                  ListTile(
                    leading: const Icon(Icons.flag_outlined, color: Colors.red),
                    title: const Text('신고하기'),
                    onTap: () {
                      Navigator.pop(context);
                      _reportStory(story);
                    },
                  ),
                
                // 저장하기 (모든 사용자)
                Consumer<StoryProvider>(
                  builder: (context, provider, child) {
                    final latestStory = provider.stories.firstWhere(
                      (s) => s.id == story.id,
                      orElse: () => currentStory,
                    );
                    
                    return ListTile(
                      leading: Icon(
                        latestStory.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                        color: latestStory.isBookmarked ? Theme.of(context).primaryColor : null,
                      ),
                      title: Text(latestStory.isBookmarked ? '저장 취소' : '저장하기'),
                      onTap: () {
                        Navigator.pop(context);
                        _toggleBookmark(currentStory);
                      },
                    );
                  },
                ),
                
                // 삭제하기 (내 스토리일 경우만)
                if (isMyStory)
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: Colors.red),
                    title: const Text('삭제하기', style: TextStyle(color: Colors.red)),
                    onTap: () {
                      Navigator.pop(context);
                      _deleteStory(story);
                    },
                  ),
                
                // 취소
                ListTile(
                  leading: const Icon(Icons.close),
                  title: const Text('취소'),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _reportStory(Story story) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('신고하기'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('이 스토리를 신고하시겠습니까?'),
            const SizedBox(height: 16),
            const Text(
              '신고 사유를 선택해주세요:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...[
              '부적절한 콘텐츠',
              '저작권 침해',
              '허위 정보',
              '스팸/광고',
              '기타',
            ].map((reason) => RadioListTile<String>(
              title: Text(reason),
              value: reason,
              groupValue: null,
              onChanged: (value) {
                Navigator.pop(context);
                _submitReport(story, value!);
              },
            )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
        ],
      ),
    );
  }

  void _toggleBookmark(Story story) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (!authProvider.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그인이 필요합니다')),
      );
      return;
    }

    // 현재 상태 저장
    final wasBookmarked = story.isBookmarked;
    
    final storyProvider = Provider.of<StoryProvider>(context, listen: false);
    final success = await storyProvider.toggleBookmark(story.id);
    
    if (mounted && success) {
      // widget.stories 리스트도 업데이트
      final updatedStory = widget.stories[_currentIndex].copyWith(
        isBookmarked: !wasBookmarked,
      );
      widget.stories[_currentIndex] = updatedStory;
      
      // 메시지는 새로운 상태에 따라 표시
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(!wasBookmarked ? '저장되었습니다.' : '저장이 취소되었습니다.'),
        ),
      );
      
      // UI 업데이트를 위해 setState 호출
      setState(() {});
    }
  }

  void _submitReport(Story story, String reason) async {
    final storyProvider = Provider.of<StoryProvider>(context, listen: false);
    final success = await storyProvider.reportStory(story.id, reason);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? '신고가 접수되었습니다.' : '신고 접수에 실패했습니다.'),
        ),
      );
    }
  }

  void _deleteStory(Story story) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('스토리 삭제'),
        content: const Text('이 스토리를 삭제하시겠습니까?\n삭제된 스토리는 복구할 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              
              // 서버에 삭제 요청
              final storyProvider = Provider.of<StoryProvider>(context, listen: false);
              final success = await storyProvider.deleteStory(story.id);
              
              if (mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('스토리가 삭제되었습니다.')),
                  );
                  // 화면 닫기
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('스토리 삭제에 실패했습니다.')),
                  );
                }
              }
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 스토리 페이지 뷰
          Consumer<StoryProvider>(
            builder: (context, storyProvider, child) {
              return PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                onPageChanged: _onPageChanged,
                itemCount: widget.stories.length,
                itemBuilder: (context, index) {
                  // Provider에서 최신 상태 가져오기
                  final story = widget.stories[index];
                  final providerStory = storyProvider.stories.firstWhere(
                    (s) => s.id == story.id,
                    orElse: () => story,
                  );
                  
                  // 북마크 상태만 업데이트
                  final updatedStory = story.copyWith(
                    isBookmarked: providerStory.isBookmarked,
                  );
                  
                  return _StoryView(
                    story: updatedStory,
                    videoController: _videoControllers[index],
                  );
                },
              );
            },
          ),
          
          // 상단 버튼들
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 뒤로가기 버튼 (왼쪽)
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 28,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black26,
                    ),
                  ),
                  
                  // 더보기 버튼 (오른쪽)
                  IconButton(
                    onPressed: () => _showMoreOptions(context, widget.stories[_currentIndex]),
                    icon: const Icon(
                      Icons.more_vert,
                      color: Colors.white,
                      size: 28,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black26,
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
}

class _StoryView extends StatefulWidget {
  final Story story;
  final VideoPlayerController? videoController;

  const _StoryView({
    required this.story,
    this.videoController,
  });

  @override
  State<_StoryView> createState() => _StoryViewState();
}

class _StoryViewState extends State<_StoryView> {
  late Story _currentStory;

  @override
  void initState() {
    super.initState();
    _currentStory = widget.story;
  }

  @override
  void didUpdateWidget(_StoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.story.id != widget.story.id) {
      _currentStory = widget.story;
    } else if (oldWidget.story.isBookmarked != widget.story.isBookmarked) {
      // 북마크 상태가 변경된 경우 업데이트
      setState(() {
        _currentStory = widget.story;
      });
    }
  }

  void _toggleLike() async {
    final authProvider = context.read<AuthProvider>();
    if (!authProvider.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그인이 필요합니다')),
      );
      return;
    }

    final storyProvider = context.read<StoryProvider>();
    final success = await storyProvider.toggleLike(_currentStory.id);
    
    if (success) {
      setState(() {
        _currentStory = _currentStory.copyWith(
          isLiked: !_currentStory.isLiked,
          likeCount: _currentStory.isLiked 
              ? _currentStory.likeCount - 1 
              : _currentStory.likeCount + 1,
        );
      });
    }
  }

  void _showComments() async {
    final initialCommentsCount = _currentStory.commentsCount;
    
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentsScreen(
        storyId: _currentStory.id,
        onCommentsUpdated: (newCount) {
          // 댓글 수 업데이트
          if (mounted && newCount != initialCommentsCount) {
            setState(() {
              _currentStory = _currentStory.copyWith(
                commentsCount: newCount,
              );
            });
            
            // Provider에서도 업데이트
            final storyProvider = context.read<StoryProvider>();
            storyProvider.updateStoryCommentsCount(_currentStory.id, newCount);
          }
        },
      ),
    );
  }

  void _shareStory() {
    Share.share(
      '${_currentStory.title}\n\n${_currentStory.content ?? ""}\n\nStory Book에서 더 많은 이야기를 만나보세요!',
      subject: _currentStory.title,
    );
  }
  
  void _requestMatching(BuildContext context) async {
    if (_currentStory.guideId == null) return;
    
    // 매칭 요청 다이얼로그
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('매칭 요청'),
        content: const Text('이 가이드에게 온라인 채팅 매칭을 요청하시겠습니까?\n가이드가 수락하면 채팅이 시작됩니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('매칭 요청'),
          ),
        ],
      ),
    );
    
    if (confirmed != true || !mounted) return;
    
    try {
      // 로딩 표시
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );
      
      final matchingProvider = context.read<MatchingProvider>();
      await matchingProvider.createMatchingRequest(
        guideId: _currentStory.guideId!,
        storyId: _currentStory.id,
        matchingType: MatchingType.online_chat,
        requestedDate: DateTime.now(),
      );
      
      // 로딩 다이얼로그 닫기
      if (mounted) Navigator.pop(context);
      
      // 성공 메시지
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('매칭 요청이 전송되었습니다. 가이드가 수락하면 채팅을 시작할 수 있습니다.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // 로딩 다이얼로그 닫기
      if (mounted) Navigator.pop(context);
      
      // 오류 메시지 처리
      String errorMessage = e.toString();
      
      // "Exception: " 텍스트 제거
      if (errorMessage.startsWith('Exception: ')) {
        errorMessage = errorMessage.replaceFirst('Exception: ', '');
      }
      
      // 중복 매칭 신청인 경우 특별한 아이콘과 함께 표시
      if (errorMessage.contains('이미') && errorMessage.contains('매칭')) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(child: Text(errorMessage)),
                ],
              ),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } else {
        // 기타 오류
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 미디어 콘텐츠
        if (widget.story.mediaType == MediaType.video && widget.videoController != null)
          Center(
            child: AspectRatio(
              aspectRatio: widget.videoController!.value.aspectRatio,
              child: VideoPlayer(widget.videoController!),
            ),
          )
        else if (widget.story.mediaUrl.isNotEmpty)
          NetworkImageHelper.loadImage(
            url: widget.story.mediaUrl,
            fit: BoxFit.cover,
            errorWidget: Container(
              color: Colors.grey[900],
              child: const Center(
                child: Icon(
                  Icons.broken_image,
                  color: Colors.grey,
                  size: 80,
                ),
              ),
            ),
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
                _currentStory.title,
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
              if (_currentStory.content != null)
                Text(
                  _currentStory.content!,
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
                  if (_currentStory.regionName != null) ...[
                    const Icon(
                      Icons.location_on,
                      color: Colors.white70,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _currentStory.regionName!,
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
                      _currentStory.authorNickname.substring(0, 1),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _currentStory.authorNickname,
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
                icon: _currentStory.isLiked ? Icons.favorite : Icons.favorite_border,
                label: _currentStory.likeCount.toString(),
                iconColor: _currentStory.isLiked ? Colors.red : Colors.white,
                onTap: _toggleLike,
              ),
              const SizedBox(height: 20),
              
              // 댓글
              _ActionButton(
                icon: Icons.comment_outlined,
                label: _currentStory.commentsCount.toString(),
                onTap: _showComments,
              ),
              const SizedBox(height: 20),
              
              // 공유
              _ActionButton(
                icon: Icons.share_outlined,
                label: '공유',
                onTap: _shareStory,
              ),
              
              // 매칭 버튼 (본인 스토리가 아니고 가이드가 있는 경우만)
              Consumer2<AuthProvider, MatchingProvider>(
                builder: (context, authProvider, matchingProvider, child) {
                  // 로그인 확인
                  if (!authProvider.isAuthenticated) {
                    return const SizedBox.shrink();
                  }
                  
                  // 본인 스토리인지 확인
                  if (authProvider.user?.id == _currentStory.userId) {
                    return const SizedBox.shrink();
                  }
                  
                  // 가이드 ID가 있는지 확인
                  if (_currentStory.guideId == null) {
                    return const SizedBox.shrink();
                  }
                  
                  return Column(
                    children: [
                      const SizedBox(height: 20),
                      _ActionButton(
                        icon: Icons.chat_bubble_outline,
                        label: '매칭',
                        onTap: () => _requestMatching(context),
                        iconColor: Theme.of(context).primaryColor,
                      ),
                    ],
                  );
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
  final Color? iconColor;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: iconColor ?? Colors.white,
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
      ),
    );
  }
}
