import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/story_provider.dart';
import '../models/story.dart';
import '../models/simple_region.dart';
import 'story_detail_screen.dart';
import '../utils/network_image_helper.dart';

class RegionalStoriesScreen extends StatefulWidget {
  final String regionName;
  final String? cityName;

  const RegionalStoriesScreen({
    super.key,
    required this.regionName,
    this.cityName,
  });

  @override
  State<RegionalStoriesScreen> createState() => _RegionalStoriesScreenState();
}

class _RegionalStoriesScreenState extends State<RegionalStoriesScreen> {
  final ScrollController _scrollController = ScrollController();
  List<Story> _stories = [];
  bool _isLoading = false;
  int _currentPage = 1;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadStories();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreStories();
    }
  }

  Future<void> _loadStories({bool isRefresh = false}) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      if (isRefresh) {
        _currentPage = 1;
        _hasMore = true;
      }
    });

    try {
      final storyProvider = context.read<StoryProvider>();
      final stories = await storyProvider.getRegionalStories(
        cityName: widget.cityName ?? widget.regionName,
        page: _currentPage,
        limit: 20,
      );

      setState(() {
        if (isRefresh) {
          _stories = stories;
        } else {
          _stories.addAll(stories);
        }
        _hasMore = stories.length >= 20;
        if (_hasMore) _currentPage++;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Error loading regional stories: $error');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMoreStories() async {
    if (!_hasMore || _isLoading) return;
    await _loadStories();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(
          widget.regionName,
          style: const TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _stories.isEmpty && _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          : _stories.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.video_library_outlined,
                        size: 80,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${widget.regionName}의 스토리가 없습니다',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _loadStories(isRefresh: true),
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _stories.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= _stories.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(color: Colors.white),
                          ),
                        );
                      }

                      final story = _stories[index];
                      return GestureDetector(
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
                        child: Container(
                          height: MediaQuery.of(context).size.height * 0.8,
                          margin: const EdgeInsets.symmetric(vertical: 8.0),
                          child: _StoryCard(story: story),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  final Story story;

  const _StoryCard({required this.story});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 배경 이미지/썸네일
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: _buildThumbnail(),
        ),
        
        // 그라데이션 오버레이
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.transparent,
                Colors.black.withOpacity(0.8),
              ],
              stops: const [0.0, 0.6, 1.0],
            ),
          ),
        ),
        
        // 콘텐츠 정보
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                story.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              if (story.content != null && story.content!.isNotEmpty)
                Text(
                  story.content!,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.favorite,
                    color: Colors.white.withOpacity(0.8),
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatCount(story.likeCount),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.remove_red_eye,
                    color: Colors.white.withOpacity(0.8),
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatCount(story.viewCount),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.comment,
                    color: Colors.white.withOpacity(0.8),
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatCount(story.commentsCount ?? 0),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        // 미디어 타입 표시
        if (story.mediaType == MediaType.video)
          Positioned(
            top: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildThumbnail() {
    if (story.thumbnailUrl != null && story.thumbnailUrl!.isNotEmpty) {
      return NetworkImageHelper.loadImage(
        url: story.thumbnailUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorWidget: _buildPlaceholder(),
      );
    }
    
    if (story.mediaType == MediaType.image && story.mediaUrl.isNotEmpty) {
      return NetworkImageHelper.loadImage(
        url: story.mediaUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorWidget: _buildPlaceholder(),
      );
    }
    
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.grey[900],
      child: Center(
        child: Icon(
          story.mediaType == MediaType.video ? Icons.movie : Icons.image,
          color: Colors.grey[600],
          size: 60,
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}
