import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/story_provider.dart';
import '../providers/region_provider.dart';
import '../models/story.dart';
import '../utils/network_image_helper.dart';
import 'region_selection_screen.dart';
import 'story_detail_screen.dart';
import 'package:video_player/video_player.dart';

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
        child: SingleChildScrollView(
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
                        final selectedRegion = regionProvider.selectedSimpleRegion;
                        return InkWell(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const RegionSelectionScreen(),
                              ),
                            );
                            
                            if (mounted) {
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
                                  selectedRegion?.displayName ?? '전체 지역',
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
                height: 300,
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
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.video_library_outlined,
                              size: 80,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '아직 스토리가 없습니다',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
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
                        
                        return Padding(
                          padding: EdgeInsets.only(
                            right: index != storyProvider.stories.length - 1 ? 12 : 0,
                          ),
                          child: AspectRatio(
                            aspectRatio: 9 / 16,
                            child: _StoryThumbnailCard(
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
                            ),
                          ),
                        );
                        },
                        );
                        },
                        ),
                        ),
              
              // 지역별 스토리 제목
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: const Text(
                  '지역별 스토리',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              
              // 지도 이미지
              LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    onTapDown: (TapDownDetails details) {
                      final RenderBox box = context.findRenderObject() as RenderBox;
                      final Offset localPosition = box.globalToLocal(details.globalPosition);
                      final double dx = localPosition.dx / constraints.maxWidth;
                      final double dy = localPosition.dy / constraints.maxHeight;
                      
                      // 각 도별 영역 판별
                      if (dx > 0.6 && dy < 0.3) {
                        print('강원도가 찍혔습니다');
                      } else if (dx < 0.4 && dy < 0.4) {
                        print('경기도가 찍혔습니다');
                      } else if (dx < 0.3 && dy > 0.3 && dy < 0.5) {
                        print('충청도가 찍혔습니다');
                      } else if (dx < 0.4 && dy > 0.5 && dy < 0.8) {
                        print('전라도가 찍혔습니다');
                      } else if (dx > 0.5 && dy > 0.4 && dy < 0.8) {
                        print('경상도가 찍혔습니다');
                      } else if (dx < 0.5 && dy > 0.85) {
                        print('제주도가 찍혔습니다');
                      } else {
                        print('선택된 지역이 없습니다');
                      }
                      
                      // 디버깅용 좌표 출력
                      print('Tap position: dx=$dx, dy=$dy');
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      child: Image.asset(
                        'assets/images/korea_map.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoryThumbnailCard extends StatelessWidget {
  final Story story;
  final VoidCallback onTap;

  const _StoryThumbnailCard({
    required this.story,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.black,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 썸네일 이미지
              _buildThumbnail(),
              
              // 그라데이션 오버레이
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withOpacity(0.8),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
              
              // 미디어 타입 아이콘
              if (story.mediaType == MediaType.video)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              
              // 하단 정보
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 제목
                    Text(
                      story.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 4,
                            color: Colors.black,
                          ),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    
                    // 지역 및 조회수
                    Row(
                      children: [
                        if (story.regionName != null) ...[
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: Colors.white.withOpacity(0.9),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              story.regionName!,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        Icon(
                          Icons.remove_red_eye,
                          size: 14,
                          color: Colors.white.withOpacity(0.9),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatViewCount(story.viewCount),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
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
      ),
    );
  }

  Widget _buildThumbnail() {
    // 썸네일 URL이 있으면 사용 (비디오든 이미지든)
    if (story.thumbnailUrl != null && story.thumbnailUrl!.isNotEmpty) {
      debugPrint('Loading thumbnail from: ${story.thumbnailUrl}');
      return NetworkImageHelper.loadImage(
        url: story.thumbnailUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorWidget: _buildPlaceholder(),
      );
    }
    
    // 이미지 타입이면 미디어 URL 사용
    if (story.mediaType == MediaType.image && story.mediaUrl.isNotEmpty) {
      debugPrint('Loading image from: ${story.mediaUrl}');
      return NetworkImageHelper.loadImage(
        url: story.mediaUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorWidget: _buildPlaceholder(),
      );
    }
    
    // 비디오인데 썸네일이 없는 경우 기본 플레이스홀더
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    // 비디오 타입인 경우 비디오 아이콘 표시
    if (story.mediaType == MediaType.video) {
      return Container(
        color: Colors.grey[900],
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.movie,
              color: Colors.grey[600],
              size: 60,
            ),
            const SizedBox(height: 8),
            Text(
              '동영상',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }
    
    // 이미지 타입인 경우
    return Container(
      color: Colors.grey[800],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_not_supported,
            color: Colors.grey[600],
            size: 60,
          ),
          const SizedBox(height: 8),
          Text(
            '이미지 없음',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
  
  String _formatViewCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}
