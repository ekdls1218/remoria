import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/user_service.dart';
import 'guide_story_create_screen.dart';

class CreateStoryScreen extends StatefulWidget {
  const CreateStoryScreen({super.key});

  @override
  State<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends State<CreateStoryScreen> {
  final UserService _userService = UserService();
  Map<String, dynamic>? _guideStatus;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkGuideStatus();
  }

  Future<void> _checkGuideStatus() async {
    final status = await _userService.getGuideStatus();
    if (mounted) {
      setState(() {
        _guideStatus = status;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFFAF9F6),
        body: const Center(
          child: CircularProgressIndicator(
            color: Color(0xFFB8B299),
          ),
        ),
      );
    }
    
    // 가이드이고 승인된 경우
    if (_guideStatus != null && 
        _guideStatus!['is_guide'] && 
        _guideStatus!['is_approved']) {
      return const GuideStoryCreateScreen();
    }
    
    // 가이드가 아니거나 승인 대기중인 경우
    return Scaffold(
      appBar: AppBar(
        title: const Text('스토리 생성'),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 100,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 24),
              Text(
                _guideStatus != null && _guideStatus!['is_guide']
                    ? '가이드 승인을 기다리고 있습니다'
                    : '가이드만 스토리를 생성할 수 있습니다',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                _guideStatus != null && _guideStatus!['is_guide']
                    ? '승인까지 최대 48시간이 소요될 수 있습니다'
                    : '마이페이지에서 가이드 신청을 해주세요',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              if (_guideStatus == null || !_guideStatus!['is_guide'])
                ElevatedButton(
                  onPressed: () async {
                    final result = await Navigator.pushNamed(
                      context,
                      '/guide-apply',
                    );
                    
                    if (result == true) {
                      _checkGuideStatus();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('가이드 신청하러 가기'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
