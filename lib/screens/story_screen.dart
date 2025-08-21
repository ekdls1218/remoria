import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/story_provider.dart';
import '../providers/region_provider.dart';
import '../models/story.dart';
import '../utils/network_image_helper.dart';
import 'region_selection_screen.dart';
import 'story_detail_screen.dart';
import 'region_stories_screen.dart';
import 'all_stories_screen.dart';
import 'dart:math' as math;

class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key});

  @override
  State<StoryScreen> createState() => StoryScreenState();
}

class StoryScreenState extends State<StoryScreen> {
  SortOrder _sortOrder = SortOrder.latest;
  
  @override
  void initState() {
    super.initState();
    // 초기 데이터 로드
    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadStories();
    });
  }
  
  void loadStories() {
    // 전체 스토리 로드 (지역 필터 없이, 10개씩)
    final storyProvider = context.read<StoryProvider>();
    storyProvider.setSelectedRegion(null); // 지역 필터 초기화
    storyProvider.loadStories(limit: 10);
    context.read<RegionProvider>().loadRegions();
  }
  
  void _loadRegionalStories() {
    // 지역별 스토리는 지도 클릭 시에만 사용하므로 이 메서드는 사용하지 않음
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // 상단 헤더
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Center(
                    // 정렬 토글 및 상세보기 버튼
                    child:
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
                          style: ButtonStyle(
                            side: MaterialStateProperty.all(
                              BorderSide(color: Color(0xFFDDDDDD))
                            ),
                            shape: MaterialStateProperty.all(
                              RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12), // radius 조절
                              ),
                            ),
                            backgroundColor: MaterialStateProperty.resolveWith((states) {
                              if (states.contains(MaterialState.selected)) {
                                return Colors.white;
                              }
                              return Color(0xFFF3F3F3);
                            }),
                            foregroundColor: MaterialStateProperty.resolveWith((states) {
                              if (states.contains(MaterialState.selected)) {
                                return Color(0xFF4A4A4A); // 선택 글자 색
                              }
                              return Color(0xFFB3B3B3); // 비선택 글자 색
                            }),
                          ),
                        ),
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
                      itemCount: math.min(storyProvider.stories.length, 10), // 최대 10개로 제한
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
              
              // 지역별 스토리 섹션
              Container(
                color: Colors.white,
                margin: const EdgeInsets.only(top: 16),
                child: Column(
                  children: [
                    // 지역별 스토리 헤더
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            children: [
                              Text(
                                '지역 이야기',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF4A4A4A)
                                ),
                              ),
                              Container(
                                  margin: const EdgeInsets.only(top: 2),
                                  height: 2,
                                  width: 50,
                                  color: Color(0xFFFE7B29)
                              ),
                            ],
                          ),
                          // 지역 선택 버튼
                          Consumer<RegionProvider>(
                            builder: (context, regionProvider, child) {
                              final selectedRegion = regionProvider.selectedSimpleRegion;
                              return InkWell(
                                onTap: () async {
                                  final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const RegionSelectionScreen(),
                                    ),
                                  );
                                  
                                  // 지역이 선택되었고 전체 지역이 아닌 경우
                                  if (mounted && regionProvider.selectedSimpleRegion != null) {
                                    // 선택된 세부 지역의 스토리 화면으로 이동
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => RegionStoriesScreen(
                                          regionCategory: regionProvider.selectedSimpleRegion!.name,
                                          isDetailedRegion: true,  // 세부 지역임을 표시
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.grey[300]!,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.location_on,
                                        size: 16,
                                        color: Colors.grey[700],
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        selectedRegion?.displayName ?? '전체 지역',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_drop_down,
                                        size: 20,
                                        color: Colors.grey[700],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    
                    // 지역별 인기 스토리 리스트 (제거)
                    
                    const SizedBox(height: 20),
                    
                    // 지도 이미지
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: GestureDetector(
                        onTapDown: (TapDownDetails details) {
                          // 이미지의 실제 렌더링된 크기를 기준으로 계산
                          final Offset localPosition = details.localPosition;

                          // 이미지 컨테이너의 패딩을 고려
                          final double imageWidth = MediaQuery.of(context).size.width - 32; // padding 16 * 2
                          final double imageHeight = imageWidth * 1.2; // 한국 지도의 대략적인 비율

                          // 터치 좌표 -> 상태 좌표(0~1)
                          final double dx = localPosition.dx / imageWidth;
                          final double dy = localPosition.dy / imageHeight;

                          // 클릭 좌표 출력
                          print('=== 지도 클릭 ===');
                          print('절대 좌표: x=${localPosition.dx}, y=${localPosition.dy}');
                          print('상대 좌표: x=$dx, y=$dy');
                          print('이미지 크기: $imageWidth x $imageHeight');

                          // 각 지역의 중심점 정의 (실제 클릭 로그를 기반으로 조정)
                          final Map<String, Map<String, double>> regionCenters = {
                            '서울\n경기': {'x': 0.38, 'y': 0.29},   // 서울/경기 위치
                            '강원': {'x': 0.61, 'y': 0.17},     // 강원도 중심
                            '충청': {'x': 0.37, 'y': 0.40},     // 충청도 중심
                            '전라': {'x': 0.32, 'y': 0.65},     // 전라도 중심
                            '경상': {'x': 0.65, 'y': 0.54},     // 경상도 중심
                            '제주': {'x': 0.16, 'y': 1.05},     // 제주도 중심
                          };


                          String? selectedRegion; // 현재 선택된 지역
                          double minDistance = double.infinity; // 가장 가까운 거리 값

                          // 모든 지역 중심 좌표 하나씩 순회
                          regionCenters.forEach((region, center) {
                            // 유클리드 거리 계산
                            double distance = math.sqrt(
                              math.pow(dx - center['x']!, 2) +
                              math.pow(dy - center['y']!, 2)
                            );

                            print('$region - 중심점: (${center['x']}, ${center['y']}), 거리: $distance');

                            // 반경 0.25 내에 있으면서 가장 가까운 지역 선택
                            if (distance < 0.25 && distance < minDistance) {
                              minDistance = distance;
                              selectedRegion = region;
                            }
                          });

                          print('선택된 지역: $selectedRegion');
                          print('================');

                          if (selectedRegion != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RegionStoriesScreen(
                                  regionCategory: selectedRegion!,
                                ),
                              ),
                            );
                          }
                        },

                        child: AspectRatio(
                            aspectRatio: 1 / 1.2,
                            child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final w = constraints.maxWidth;
                                  final h = constraints.maxHeight;

                                  // 원하는 버튼 지름 (반응형)
                                  final double dotDiameter = w * 0.14;
                                  final double radius = dotDiameter / 2;

                                  // 기존에 쓰던 지역 중심 좌표(0~1) 재사용
                                  final Map<String, Offset> regionCenters = {
                                    '서울\n경기': const Offset(0.38, 0.20),
                                    '강원': const Offset(0.61, 0.17),
                                    '충청': const Offset(0.37, 0.40),
                                    '전라': const Offset(0.32, 0.65),
                                    '경상': const Offset(0.65, 0.54),
                                    '제주': const Offset(0.16, 0.95),
                                  };
                                return Stack(
                                  children: [
                                    Positioned.fill(
                                        child: Image.asset(
                                          'assets/images/korea_map4.png',
                                          fit: BoxFit.contain,
                                        ),
                                    ),
                                    // 지역별 동그란 버튼
                                    ...regionCenters.entries.map((e) {
                                      final region = e.key;
                                      final pos = e.value; // 0~1 상대좌표
                                      final left = pos.dx * w - radius;
                                      final top  = pos.dy * h - radius;

                                      return Positioned(
                                        left: left,
                                        top: top,
                                        width: dotDiameter,
                                        height: dotDiameter,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Color(0xFFFFF0BD),
                                            foregroundColor: Color(0xFF4A4A4A),
                                            padding: EdgeInsets.zero,
                                            shape: const CircleBorder(),
                                          ),
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => RegionStoriesScreen(
                                                  regionCategory: region,
                                                ),
                                              ),
                                            );
                                          },
                                          child: Text(
                                              region,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800
                                              ),
                                          ),
                                        ),
                                      );
                                    }).toList(),

                                  ],
                                );
                                },
                            ),
                        ),
                        // child: Container(
                        //   padding: const EdgeInsets.all(16),
                        //   child: Image.asset(
                        //     'assets/images/korea_map4.png',
                        //     fit: BoxFit.contain,
                        //   ),
                        // ),
                      ),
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
                    
                    // 지역 정보만 표시 (조회수 제거)
                    if (story.regionName != null)
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: Colors.white.withOpacity(0.9),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            story.regionName!,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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

// 지역별 인기 스토리 카드
class _RegionalStoryCard extends StatelessWidget {
  final Story story;
  final int rank;
  final VoidCallback onTap;

  const _RegionalStoryCard({
    required this.story,
    required this.rank,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[100],
        ),
        child: Stack(
          children: [
            // 썸네일
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _buildThumbnail(),
            ),
            
            // 그라데이션 오버레이
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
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
            
            // 순위 배지
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: rank <= 3 ? Colors.orange : Colors.grey[700],
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    rank.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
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
                  Text(
                    story.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.favorite,
                        size: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatCount(story.likeCount),
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.remove_red_eye,
                        size: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatCount(story.viewCount),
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
      color: Colors.grey[300],
      child: Center(
        child: Icon(
          story.mediaType == MediaType.video ? Icons.movie : Icons.image,
          color: Colors.grey[600],
          size: 40,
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
