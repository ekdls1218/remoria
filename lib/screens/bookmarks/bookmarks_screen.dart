import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/story.dart';
import '../../providers/story_provider.dart';
import '../../widgets/story_viewer.dart';
import '../../utils/network_image_helper.dart';
import '../story_detail_screen.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  List<Story> _bookmarkedStories = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _loadMoreBookmarks();
      }
    }
  }

  Future<void> _loadBookmarks() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _currentPage = 1;
    });

    try {
      final storyProvider = context.read<StoryProvider>();
      final bookmarks = await storyProvider.getMyBookmarks(page: 1);
      
      setState(() {
        _bookmarkedStories = bookmarks;
        _hasMore = bookmarks.length >= 20;
        _currentPage = 2;
      });
    } catch (e) {
      debugPrint('북마크 로드 에러: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('북마크를 불러오는데 실패했습니다')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMoreBookmarks() async {
    if (_isLoading || !_hasMore) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final storyProvider = context.read<StoryProvider>();
      final moreBookmarks = await storyProvider.getMyBookmarks(page: _currentPage);
      
      setState(() {
        _bookmarkedStories.addAll(moreBookmarks);
        _hasMore = moreBookmarks.length >= 20;
        _currentPage++;
      });
    } catch (e) {
      debugPrint('추가 북마크 로드 에러: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _openStoryDetail(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StoryDetailScreen(
          stories: _bookmarkedStories,
          initialIndex: index,
        ),
      ),
    ).then((_) {
      // 상세 화면에서 돌아왔을 때 목록 새로고침
      _loadBookmarks();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('즐겨찾기'),
        centerTitle: true,
      ),
      body: _isLoading && _bookmarkedStories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _bookmarkedStories.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.bookmark_border,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '저장한 스토리가 없습니다',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '마음에 드는 스토리를 저장해보세요',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadBookmarks,
                  child: GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 9 / 16,
                    ),
                    itemCount: _bookmarkedStories.length + (_isLoading && _hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _bookmarkedStories.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      final story = _bookmarkedStories[index];
                      return _BookmarkItem(
                        story: story,
                        onTap: () => _openStoryDetail(index),
                      );
                    },
                  ),
                ),
    );
  }
}

class _BookmarkItem extends StatelessWidget {
  final Story story;
  final VoidCallback onTap;

  const _BookmarkItem({
    required this.story,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[200],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 썸네일 이미지
            if (story.thumbnailUrl != null && story.thumbnailUrl!.isNotEmpty)
              NetworkImageHelper.loadImage(
                url: story.thumbnailUrl!,
                fit: BoxFit.cover,
                errorWidget: Container(
                  color: Colors.grey[300],
                  child: const Icon(
                    Icons.image_not_supported,
                    color: Colors.grey,
                    size: 50,
                  ),
                ),
              )
            else if (story.mediaUrl.isNotEmpty)
              NetworkImageHelper.loadImage(
                url: story.mediaUrl,
                fit: BoxFit.cover,
                errorWidget: Container(
                  color: Colors.grey[300],
                  child: const Icon(
                    Icons.image_not_supported,
                    color: Colors.grey,
                    size: 50,
                  ),
                ),
              )
            else
              Container(
                color: Colors.grey[300],
                child: const Icon(
                  Icons.image,
                  color: Colors.grey,
                  size: 50,
                ),
              ),
            
            // 그라데이션 오버레이
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.7),
                  ],
                ),
              ),
            ),
            
            // 스토리 정보
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 미디어 타입 아이콘
                  if (story.mediaType == MediaType.video)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 16,
                          ),
                          SizedBox(width: 4),
                          Text(
                            '동영상',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  
                  // 제목
                  Text(
                    story.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  
                  // 작성자
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: Colors.white24,
                        child: Text(
                          story.authorNickname.substring(0, 1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          story.authorNickname,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  
                  // 좋아요 수
                  Row(
                    children: [
                      const Icon(
                        Icons.favorite,
                        color: Colors.white70,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${story.likeCount}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
