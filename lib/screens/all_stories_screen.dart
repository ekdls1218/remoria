import 'package:flutter/material.dart';
import '../models/story.dart';  // SortOrder import 추가
import '../widgets/story_list_view.dart';

class AllStoriesScreen extends StatelessWidget {
  final SortOrder sortOrder;

  const AllStoriesScreen({
    Key? key,
    required this.sortOrder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StoryListView(
      listType: sortOrder == SortOrder.latest 
          ? StoryListType.latest 
          : StoryListType.popular,
      title: sortOrder == SortOrder.latest ? '최신 스토리' : '인기 스토리',
    );
  }
}
