import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/story_provider.dart';
import '../providers/auth_provider.dart';
import '../models/story.dart';
import '../utils/network_image_helper.dart';
import '../screens/story_detail_screen.dart';
import 'story_list_item.dart';

enum StoryListType {
  latest,      // 최신순
  popular,     // 인기순
  region,      // 지역별
  city,        // 도시별
}

class StoryListView extends StatefulWidget {
  final StoryListType listType;
  final String? regionOrCity;  // 지역/도시 필터용
  final String title;
  
  const StoryListView({
    Key? key,
    required this.listType,
    required this.title,
    this.regionOrCity,
  }) : super(key: key);

  @override
  State<StoryListView> createState() => _StoryListViewState();
}

class _StoryListViewState extends State<StoryListView> {
  final ScrollController _scrollController = ScrollController();
  List<Story> _stories = [];
  int _currentPage = 1;
  bool _isLoading = false;
  bool _hasMore = true;
  static const int _pageSize = 10;  // 페이지당 로드할 아이템 수
  
  @override
  void initState() {
    super.initState();
    _loadStories();
    _scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    // 스크롤 위치가 끝에서 500px 이내에 도달하면 다음 페이지 로드
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 500) {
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
      
      switch (widget.listType) {
        case StoryListType.latest:
        case StoryListType.popular:
          // 정렬 순서 설정
          storyProvider.setSortOrder(
            widget.listType == StoryListType.latest ? SortOrder.latest : SortOrder.popular
          );
          // 스토리 로드 (10개씩)
          await storyProvider.loadStories(refresh: true, limit: _pageSize);
          setState(() {
            _stories = List.from(storyProvider.stories);
            _currentPage = 1;
            _hasMore = storyProvider.hasMore;
          });
          break;
          
        case StoryListType.region:
          // 지역별 스토리 로드 (10개씩)
          final result = await storyProvider.getStoriesByRegion(
            regionCategory: widget.regionOrCity!,
            page: 1,
            limit: _pageSize,
          );
          setState(() {
            _stories = result['stories'] as List<Story>;
            _currentPage = 1;
            _hasMore = _stories.length >= _pageSize;
          });
          break;
          
        case StoryListType.city:
          // 도시별 스토리 로드 (10개씩)
          final result = await storyProvider.getStoriesByCity(
            city: widget.regionOrCity!,
            page: 1,
            limit: _pageSize,
          );
          setState(() {
            _stories = result['stories'] as List<Story>;
            _currentPage = 1;
            _hasMore = _stories.length >= _pageSize;
          });
          break;
      }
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
      
      switch (widget.listType) {
        case StoryListType.latest:
        case StoryListType.popular:
          await storyProvider.loadMoreStories(limit: _pageSize);
          setState(() {
            _stories = List.from(storyProvider.stories);
            _hasMore = storyProvider.hasMore;
          });
          break;
          
        case StoryListType.region:
          final result = await storyProvider.getStoriesByRegion(
            regionCategory: widget.regionOrCity!,
            page: _currentPage + 1,
            limit: _pageSize,
          );
          final newStories = result['stories'] as List<Story>;
          setState(() {
            _stories.addAll(newStories);
            _currentPage++;
            _hasMore = newStories.length >= _pageSize;
          });
          break;
          
        case StoryListType.city:
          final result = await storyProvider.getStoriesByCity(
            city: widget.regionOrCity!,
            page: _currentPage + 1,
            limit: _pageSize,
          );
          final newStories = result['stories'] as List<Story>;
          setState(() {
            _stories.addAll(newStories);
            _currentPage++;
            _hasMore = newStories.length >= _pageSize;
          });
          break;
      }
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
          widget.title,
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
              ? _buildEmptyState()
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
                    return StoryListItem(
                      story: story,
                      stories: _stories,
                      index: index,
                      onStoryDeleted: (storyId) {
                        setState(() {
                          _stories.removeWhere((s) => s.id == storyId);
                        });
                      },
                      onBookmarkToggled: (storyId, isBookmarked) {
                        final index = _stories.indexWhere((s) => s.id == storyId);
                        if (index != -1) {
                          setState(() {
                            _stories[index] = _stories[index].copyWith(
                              isBookmarked: isBookmarked,
                            );
                          });
                        }
                      },
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    String message;
    switch (widget.listType) {
      case StoryListType.latest:
      case StoryListType.popular:
        message = '아직 스토리가 없습니다.';
        break;
      case StoryListType.region:
      case StoryListType.city:
        message = '아직 ${widget.regionOrCity} 지역의 스토리가 없습니다.';
        break;
    }
    
    return Center(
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
            message,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 16,
            ),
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
