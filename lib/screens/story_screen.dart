import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/story_provider.dart';
import '../providers/region_provider.dart';
import '../widgets/story_viewer.dart';
import 'region_selection_screen.dart';
import '../models/story.dart';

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
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 스토리 뷰어
          Consumer<StoryProvider>(
            builder: (context, storyProvider, child) {
              if (storyProvider.isLoading && storyProvider.stories.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                );
              }
              
              if (storyProvider.stories.isEmpty) {
                return const Center(
                  child: Text(
                    '아직 스토리가 없습니다',
                    style: TextStyle(color: Colors.white),
                  ),
                );
              }
              
              return PageView.builder(
                scrollDirection: Axis.vertical,
                itemCount: storyProvider.stories.length,
                onPageChanged: (index) {
                  // 마지막 스토리에 도달하면 추가 로드
                  if (index == storyProvider.stories.length - 3) {
                    storyProvider.loadMoreStories();
                  }
                },
                itemBuilder: (context, index) {
                  return StoryViewer(
                    key: ValueKey(storyProvider.stories[index].id),
                    story: storyProvider.stories[index],
                  );
                },
              );
            },
          ),
          
          // 상단 컨트롤
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                            color: Colors.black.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            children: [
                              Text(
                                selectedRegion?.regionName ?? '전체 지역',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_drop_down,
                                color: Colors.white,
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
                    style: ButtonStyle(
                      backgroundColor: MaterialStateProperty.all(
                        Colors.black.withOpacity(0.5),
                      ),
                      foregroundColor: MaterialStateProperty.all(Colors.white),
                      side: MaterialStateProperty.all(
                        const BorderSide(color: Colors.white24),
                      ),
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
