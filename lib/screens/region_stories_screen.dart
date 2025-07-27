import 'package:flutter/material.dart';
import '../widgets/story_list_view.dart';

class RegionStoriesScreen extends StatelessWidget {
  final String regionCategory;
  final bool isDetailedRegion;  // true면 region_id2, false면 region_id1

  const RegionStoriesScreen({
    Key? key,
    required this.regionCategory,
    this.isDetailedRegion = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StoryListView(
      listType: isDetailedRegion ? StoryListType.city : StoryListType.region,
      title: '$regionCategory 인기 스토리',
      regionOrCity: regionCategory,
    );
  }
}
