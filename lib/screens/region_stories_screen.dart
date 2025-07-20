import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/story_provider.dart';
import '../models/story.dart';
import '../utils/network_image_helper.dart';
import 'story_detail_screen.dart';

class RegionStoriesScreen extends StatefulWidget {
  final String regionCategory;
  final bool isDetailedRegion;  // true면 region_id2, false면 region_id1

  const RegionStoriesScreen({
    Key? key,
    required this.regionCategory,
    this.isDetailedRegion = false,
  }) : super(key: key);

  @override
  State<RegionStoriesScreen> createState() => _RegionStoriesScreenState();
}

class _RegionStoriesScreenState extends State<RegionStoriesScreen> {
  final ScrollController _scrollController = ScrollController();
  List<Story> _stories = [];
  int _currentPage = 1;
  bool _isLoading = false;
  bool _hasMore = true;
  
  @override
  void initState() {
    super.initState();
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
      Map<String, dynamic> result;
      
      if (widget.isDetailedRegion) {
        // 세부 지역(region_id2) 기준으로 조회
        result = await storyProvider.getStoriesByCity(
          city: widget.regionCategory,
          page: 1,
          limit: 20,
        );
      } else {
        // 상위 지역(region_id1) 기준으로 조회
        result = await storyProvider.getStoriesByRegion(
          regionCategory: widget.regionCategory,
          page: 1,
          limit: 20,
        );
      }

      setState(() {
        _stories = result['stories'] as List<Story>;
        _currentPage = 1;
        _hasMore = _stories.length >= 20;
      });
    } catch (e) {
      print('스토리 로딩 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('스토리를 불러올 수 없습니다.')),
        );
      }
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
      Map<String, dynamic> result;
      
      if (widget.isDetailedRegion) {
        // 세부 지역(region_id2) 기준으로 조회
        result = await storyProvider.getStoriesByCity(
          city: widget.regionCategory,
          page: _currentPage + 1,
          limit: 20,
        );
      } else {
        // 상위 지역(region_id1) 기준으로 조회
        result = await storyProvider.getStoriesByRegion(
          regionCategory: widget.regionCategory,
          page: _currentPage + 1,
          limit: 20,
        );
      }

      final newStories = result['stories'] as List<Story>;
      
      setState(() {
        _stories.addAll(newStories);
        _currentPage++;
        _hasMore = newStories.length >= 20;
      });
    } catch (e) {
      print('스토리 추가 로딩 오류: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: Text(
          '${widget.regionCategory} 인기 스토리',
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
                        '아직 ${widget.regionCategory} 지역의 스토리가 없습니다.',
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
                      
                      // 채널명 · 조회수 · 업로드일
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
                leading: Icon(Icons.playlist_add),
                title: Text('나중에 볼 동영상에 저장'),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('나중에 볼 동영상에 추가되었습니다')),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.download_outlined),
                title: Text('오프라인 저장'),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('다운로드를 시작합니다')),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.share_outlined),
                title: Text('공유'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: 공유 기능 구현
                },
              ),
              ListTile(
                leading: Icon(Icons.not_interested),
                title: Text('관심 없음'),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('피드백이 반영되었습니다')),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.flag_outlined),
                title: Text('신고'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: 신고 기능 구현
                },
              ),
              SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
