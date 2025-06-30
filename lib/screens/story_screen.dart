import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/story_provider.dart';
import '../providers/region_provider.dart';
import '../models/story.dart';
import '../widgets/korea_map_widget.dart';
import 'region_selection_screen.dart';
import 'story_detail_screen.dart';

class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key});

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  SortOrder _sortOrder = SortOrder.latest;
  
  @override
  void initState() {
    super.initState();
    // 초기 데이터 로드
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StoryProvider>().loadStories();
      context.read<RegionProvider>().loadRegions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: Column(
          children: [
            // 상단 헤더
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 지역 선택 버튼
                  Consumer<RegionProvider>(
                    builder: (context, regionProvider, child) {
                      final selectedRegion = regionProvider.selectedRegion;
                      return InkWell(
                        onTap: () async {
                          final region = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RegionSelectionScreen(),
                            ),
                          );
                          
                          if (region != null && mounted) {
                            context.read<StoryProvider>().loadStories();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on, size: 20),
                              const SizedBox(width: 4),
                              Text(
                                selectedRegion?.regionName ?? '전체 지역',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_drop_down,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  
                  // 정렬 토글
                  SegmentedButton<SortOrder>(
                    segments: const [
                      ButtonSegment(
                        value: SortOrder.latest,
                        label: Text('최신순'),
                      ),
                      ButtonSegment(
                        value: SortOrder.popular,
                        label: Text('인기순'),
                      ),
                    ],
                    selected: {_sortOrder},
                    onSelectionChanged: (Set<SortOrder> selection) {
                      setState(() {
                        _sortOrder = selection.first;
                      });
                      context.read<StoryProvider>().setSortOrder(_sortOrder);
                    },
                  ),
                ],
              ),
            ),
            
            // 썸네일 리스트
            Container(
              height: 200,
              color: Colors.white,
              margin: const EdgeInsets.only(top: 1),
              child: Consumer<StoryProvider>(
                builder: (context, storyProvider, child) {
                  if (storyProvider.isLoading && storyProvider.stories.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }
                  
                  if (storyProvider.stories.isEmpty) {
                    return const Center(
                      child: Text('아직 스토리가 없습니다'),
                    );
                  }
                  
                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(16),
                    itemCount: storyProvider.stories.length,
                    itemBuilder: (context, index) {
                      final story = storyProvider.stories[index];
                      
                      // 더 많은 스토리 로드
                      if (index == storyProvider.stories.length - 3) {
                        storyProvider.loadMoreStories();
                      }
                      
                      return _StoryThumbnail(
                        story: story,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => StoryDetailScreen(
                                stories: storyProvider.stories,
                                initialIndex: index,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            
            // 중간 콘텐츠 영역
            Expanded(
              child: Container(
                color: Colors.grey[50],
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.touch_app,
                        size: 60,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '위 썸네일을 탭하여',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '스토리를 감상하세요',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // 하단 지도
            const KoreaMapWidget(),
          ],
        ),
      ),
    );
  }
}

class _StoryThumbnail extends StatelessWidget {
  final Story story;
  final VoidCallback onTap;

  const _StoryThumbnail({
    required this.story,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 120,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 썸네일 이미지
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      story.thumbnailUrl != null
                          ? Image.network(
                              story.thumbnailUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildPlaceholder();
                              },
                            )
                          : _buildPlaceholder(),
                      
                      // 그라데이션 오버레이
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.4),
                            ],
                            stops: const [0.6, 1.0],
                          ),
                        ),
                      ),
                      
                      // 미디어 타입 아이콘
                      if (story.mediaType == MediaType.video)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(
                              Icons.play_arrow,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      
                      // 조회수
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.play_circle_outline,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${story.viewCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // 제목 및 정보
              Container(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      story.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    if (story.regionName != null)
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 12,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              story.regionName!,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
      ),
    );
  }
  
  Widget _buildPlaceholder() {
    return Container(
      color: Colors.grey[300],
      child: const Center(
        child: Icon(
          Icons.image,
          color: Colors.grey,
          size: 40,
        ),
      ),
    );
  }
}
