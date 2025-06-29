import 'package:flutter/material.dart';

class MatchingScreen extends StatefulWidget {
  final String guideId;
  final String? storyId;

  const MatchingScreen({
    super.key,
    required this.guideId,
    this.storyId,
  });

  @override
  State<MatchingScreen> createState() => _MatchingScreenState();
}

class _MatchingScreenState extends State<MatchingScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('매칭 신청'),
      ),
      body: Center(
        child: Text('매칭 화면 구현 예정\nGuide ID: ${widget.guideId}'),
      ),
    );
  }
}
