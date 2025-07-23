import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/story_provider.dart';
import '../providers/auth_provider.dart';
import '../models/story.dart';
import '../utils/network_image_helper.dart';
import 'story_detail_screen.dart';

class AllStoriesScreen extends StatefulWidget {
  final SortOrder sortOrder;

  const AllStoriesScreen({
    Key? key,
    required this.sortOrder,
  }) : super(key: key);

  @override
  State<AllStoriesScreen> createState() => _AllStoriesScreenState();
}

class _AllStoriesScreenState extends State<AllStoriesScreen> {
  final ScrollController _scrollController = ScrollController();
  List<Story> _stories = [];
  int _currentPage = 1;
  bool _isLoading = false;
  bool _hasMore = true;
  late SortOrder _sortOrder;
  
  @override
  void initState() {
    super.initState();
    _sortOrder = widget.sortOrder;
    _loadStories();
    _scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      _loadMoreStories();
    }
  }

  Future<void> _loadStories() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final storyProvider = Provider.of<StoryProvider>(context, listen: false);
      
      // 정렬 순서 설정
      storyProvider.setSortOrder(_sortOrder);
      
      // 스토리 로드
      await storyProvider.loadStories(refresh: true);
      
      setState(() {
        _stories = List.from(storyProvider.stories);
        _currentPage = 1;
        _hasMore = storyProvider.hasMore;
      });
    } catch (e) {
      print('스토리 로딩 오류: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMoreStories() async {
    if (_isLoading || !_hasMore) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final storyProvider = Provider.of<StoryProvider>(context, listen: false);
      await storyProvider.loadMoreStories();
      
      setState(() {
        _stories = List.from(storyProvider.stories);
        _hasMore = storyProvider.hasMore;
      });
    } catch (e) {
      print('스토리 추가 로딩 오류: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  String get _title {
    return _sortOrder == SortOrder.latest ? '최신 스토리' : '인기 스토리';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: Text(
          _title,
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(
            color: Colors.grey[200],
            height: 1,
          ),
        ),
      ),
      body: _stories.isEmpty && _isLoading
          ? Center(
              child: CircularProgressIndicator(),
            )
          : _stories.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.video_library_outlined,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      SizedBox(height: 16),
                      Text(
                        '아직 스토리가 없습니다.',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  itemCount: _stories.length + (_isLoading && _hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _stories.length) {
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final story = _stories[index];
                    return _buildYouTubeStyleCard(story, index);
                  },
                ),
    );
  }

  Widget _buildYouTubeStyleCard(Story story, int index) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StoryDetailScreen(
              stories: _stories,
              initialIndex: index,
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 썸네일 컨테이너
          Stack(
            children: [
              // 썸네일 이미지 (16:9 비율)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: _buildThumbnail(story),
              ),
              
              // 영상 길이 배지 (비디오인 경우만)
              if (story.mediaType == MediaType.video)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _getVideoDuration(),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          
          // 텍스트 정보 섹션
          Container(
            padding: EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 프로필 이미지
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: story.authorProfileImage != null
                      ? NetworkImage(story.authorProfileImage!)
                      : null,
                  child: story.authorProfileImage == null
                      ? Text(
                          story.authorNickname[0].toUpperCase(),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        )
                      : null,
                ),
                SizedBox(width: 12),
                
                // 텍스트 정보
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 제목
                      Text(
                        story.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 4),
                      
                      Text(
                        '${story.authorNickname} · 조회수 ${_formatViewCount(story.viewCount)} · ${_getRelativeTime(story.createdAt)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[700],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                
                // 더보기 버튼
                IconButton(
                  icon: Icon(Icons.more_vert, size: 20),
                  color: Colors.grey[700],
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                  onPressed: () {
                    _showMoreOptions(story);
                  },
                ),
              ],
            ),
          ),
          
          // 구분선
          Divider(
            height: 1,
            thickness: 0.5,
            color: Colors.grey[200],
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnail(Story story) {
    if (story.thumbnailUrl != null && story.thumbnailUrl!.isNotEmpty) {
      return NetworkImageHelper.loadImage(
        url: story.thumbnailUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorWidget: _buildPlaceholder(story),
      );
    }
    
    if (story.mediaType == MediaType.image && story.mediaUrl.isNotEmpty) {
      return NetworkImageHelper.loadImage(
        url: story.mediaUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorWidget: _buildPlaceholder(story),
      );
    }
    
    return _buildPlaceholder(story);
  }

  Widget _buildPlaceholder(Story story) {
    return Container(
      color: Colors.grey[900],
      child: Center(
        child: Icon(
          story.mediaType == MediaType.video ? Icons.movie : Icons.image,
          color: Colors.grey[600],
          size: 40,
        ),
      ),
    );
  }
  
  String _formatViewCount(int count) {
    if (count >= 100000000) {
      return '${(count / 100000000).toStringAsFixed(0)}억회';
    } else if (count >= 10000) {
      return '${(count / 10000).toStringAsFixed(0)}만회';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}천회';
    }
    return '${count}회';
  }
  
  String _getRelativeTime(DateTime createdAt) {
    final now = DateTime.now();
    final difference = now.difference(createdAt);
    
    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}년 전';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}개월 전';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}일 전';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}시간 전';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}분 전';
    } else {
      return '방금 전';
    }
  }
  
  String _getVideoDuration() {
    // 실제로는 비디오 메타데이터에서 가져와야 하지만, 
    // 현재는 임시로 랜덤한 시간을 표시
    final minutes = 3 + (DateTime.now().millisecond % 7);
    final seconds = DateTime.now().millisecond % 60;
    return '${minutes}:${seconds.toString().padLeft(2, '0')}';
  }
  
  // region_stories_screen.dart의 _showMoreOptions 메서드 재사용
  void _showMoreOptions(Story story) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isMyStory = authProvider.user?.id == story.userId;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: EdgeInsets.only(top: 12, bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  story.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: story.isBookmarked ? Theme.of(context).primaryColor : null,
                ),
                title: Text(story.isBookmarked ? '저장 취소' : '저장하기'),
                onTap: () async {
                  Navigator.pop(context);
                  
                  // 북마크 토글
                  final storyProvider = Provider.of<StoryProvider>(context, listen: false);
                  final success = await storyProvider.toggleBookmark(story.id);
                  
                  if (success) {
                    // 로컬 스토리 리스트 업데이트
                    final index = _stories.indexWhere((s) => s.id == story.id);
                    if (index != -1) {
                      setState(() {
                        _stories[index] = _stories[index].copyWith(
                          isBookmarked: !_stories[index].isBookmarked,
                        );
                      });
                    }
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          story.isBookmarked ? '저장이 취소되었습니다' : '저장되었습니다'
                        ),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.share_outlined),
                title: Text('공유'),
                onTap: () {
                  Navigator.pop(context);
                  // 공유 기능 사용
                  Share.share(
                    '${story.title}\n\n${story.content ?? ""}\n\nStory Book에서 더 많은 이야기를 만나보세요!',
                    subject: story.title,
                  );
                },
              ),
              
              // 본인 스토리인 경우 삭제, 아닌 경우 신고
              if (isMyStory)
                ListTile(
                  leading: Icon(Icons.delete_outline, color: Colors.red),
                  title: Text('삭제하기', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteStory(story);
                  },
                )
              else
                ListTile(
                  leading: Icon(Icons.flag_outlined),
                  title: Text('신고'),
                  onTap: () {
                    Navigator.pop(context);
                    _reportStory(story);
                  },
                ),
              
              SizedBox(height: 8),
            ],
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
                  // 로컬 리스트에서 제거
                  setState(() {
                    _stories.removeWhere((s) => s.id == story.id);
                  });
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('스토리가 삭제되었습니다.')),
                  );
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
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
                      Text(
                        '${story.authorNickname} · 조회수 ${_formatViewCount(story.viewCount)} · ${_getRelativeTime(story.createdAt)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[700],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                
                // 더보기 버튼
                IconButton(
                  icon: Icon(Icons.more_vert, size: 20),
                  color: Colors.grey[700],
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                  onPressed: () {
                    _showMoreOptions(story);
                  },
                ),
              ],
            ),
          ),
          
          // 구분선
          Divider(
            height: 1,
            thickness: 0.5,
            color: Colors.grey[200],
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnail(Story story) {
    if (story.thumbnailUrl != null && story.thumbnailUrl!.isNotEmpty) {
      return NetworkImageHelper.loadImage(
        url: story.thumbnailUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorWidget: _buildPlaceholder(story),
      );
    }
    
    if (story.mediaType == MediaType.image && story.mediaUrl.isNotEmpty) {
      return NetworkImageHelper.loadImage(
        url: story.mediaUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorWidget: _buildPlaceholder(story),
      );
    }
    
    return _buildPlaceholder(story);
  }

  Widget _buildPlaceholder(Story story) {
    return Container(
      color: Colors.grey[900],
      child: Center(
        child: Icon(
          story.mediaType == MediaType.video ? Icons.movie : Icons.image,
          color: Colors.grey[600],
          size: 40,
        ),
      ),
    );
  }
  
  String _formatViewCount(int count) {
    if (count >= 100000000) {
      return '${(count / 100000000).toStringAsFixed(0)}억회';
    } else if (count >= 10000) {
      return '${(count / 10000).toStringAsFixed(0)}만회';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}천회';
    }
    return '${count}회';
  }
  
  String _getRelativeTime(DateTime createdAt) {
    final now = DateTime.now();
    final difference = now.difference(createdAt);
    
    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}년 전';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}개월 전';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}일 전';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}시간 전';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}분 전';
    } else {
      return '방금 전';
    }
  }
  
  String _getVideoDuration() {
    // 실제로는 비디오 메타데이터에서 가져와야 하지만, 
    // 현재는 임시로 랜덤한 시간을 표시
    final minutes = 3 + (DateTime.now().millisecond % 7);
    final seconds = DateTime.now().millisecond % 60;
    return '${minutes}:${seconds.toString().padLeft(2, '0')}';
  }
  
  void _showMoreOptions(Story story) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isMyStory = authProvider.user?.id == story.userId;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: EdgeInsets.only(top: 12, bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  story.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: story.isBookmarked ? Theme.of(context).primaryColor : null,
                ),
                title: Text(story.isBookmarked ? '저장 취소' : '저장하기'),
                onTap: () async {
                  Navigator.pop(context);
                  
                  // 북마크 토글
                  final storyProvider = Provider.of<StoryProvider>(context, listen: false);
                  final success = await storyProvider.toggleBookmark(story.id);
                  
                  if (success) {
                    // 로컬 스토리 리스트 업데이트
                    final index = _stories.indexWhere((s) => s.id == story.id);
                    if (index != -1) {
                      setState(() {
                        _stories[index] = _stories[index].copyWith(
                          isBookmarked: !_stories[index].isBookmarked,
                        );
                      });
                    }
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          story.isBookmarked ? '저장이 취소되었습니다' : '저장되었습니다'
                        ),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.share_outlined),
                title: Text('공유'),
                onTap: () {
                  Navigator.pop(context);
                  // 공유 기능 사용
                  Share.share(
                    '${story.title}\n\n${story.content ?? ""}\n\nStory Book에서 더 많은 이야기를 만나보세요!',
                    subject: story.title,
                  );
                },
              ),
              
              // 본인 스토리인 경우 삭제, 아닌 경우 신고
              if (isMyStory)
                ListTile(
                  leading: Icon(Icons.delete_outline, color: Colors.red),
                  title: Text('삭제하기', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteStory(story);
                  },
                )
              else
                ListTile(
                  leading: Icon(Icons.flag_outlined),
                  title: Text('신고'),
                  onTap: () {
                    Navigator.pop(context);
                    _reportStory(story);
                  },
                ),
              
              SizedBox(height: 8),
            ],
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
                  // 로컬 리스트에서 제거
                  setState(() {
                    _stories.removeWhere((s) => s.id == story.id);
                  });
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('스토리가 삭제되었습니다.')),
                  );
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
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
