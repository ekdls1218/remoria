import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:story_book/screens/guide_apply_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/matching_provider.dart';
import '../services/user_service.dart';
import 'matching_management_screen.dart';
import 'my_matchings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserService _userService = UserService();
  Map<String, dynamic>? _guideStatus;
  bool _isLoadingGuideStatus = false;

  @override
  void initState() {
    super.initState();
    _loadGuideStatus();
  }

  Future<void> _loadGuideStatus() async {
    setState(() {
      _isLoadingGuideStatus = true;
    });

    final status = await _userService.getGuideStatus();
    
    setState(() {
      _guideStatus = status;
      _isLoadingGuideStatus = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;

    if (user == null) {
      return const Center(
        child: Text('로그인이 필요합니다'),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('마이페이지'),
        centerTitle: true,
        backgroundColor: const Color(0xFFEDE8D0),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.black54),
            onPressed: () {
              // TODO: 설정 화면으로 이동
            },
          ),
        ],
      ),
      backgroundColor: const Color(0xFFFAF9F6),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 프로필 정보
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFEDE8D0),
                        width: 3,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: const Color(0xFFF5F0E8),
                      backgroundImage: user.profileImage != null
                          ? NetworkImage(user.profileImage!)
                          : null,
                      child: user.profileImage == null
                          ? Text(
                              user.nickname[0],
                              style: const TextStyle(
                                fontSize: 32,
                                color: Color(0xFF8B7355),
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user.nickname,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (user.email != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      user.email!,
                      style: TextStyle(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  
                  // 가이드 상태
                  if (_isLoadingGuideStatus)
                    const CircularProgressIndicator()
                  else if (_guideStatus != null && _guideStatus!['is_guide'] == true) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _guideStatus!['is_approved']
                            ? const Color(0xFF8FBC8F)
                            : const Color(0xFFDEB887),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_user,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _guideStatus!['is_approved']
                                ? '인증된 가이드'
                                : '가이드 승인 대기중',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_guideStatus!['is_approved'] == true && _guideStatus!['guide'] != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 20),
                          const SizedBox(width: 4),
                          Text(
                            '${(_guideStatus!['guide']['rating'] ?? 0.0).toStringAsFixed(1)} (${_guideStatus!['guide']['total_reviews'] ?? 0}개 리뷰)',
                            style: TextStyle(
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ] else ...[
                    ElevatedButton.icon(
                      onPressed: () async {
                        // TODO: 가이드 신청 화면으로 이동
                        final result = await Navigator.pushNamed(
                          context,
                          '/guide-apply',
                        );
                        
                        if (result == true) {
                          _loadGuideStatus();
                        }
                      },
                      icon: const Icon(Icons.local_activity),
                      label: const Text('가이드 신청'),
                    ),
                  ],
                ],
              ),
            ),
            
            const Divider(),
            
            // 메뉴 목록
            if (_guideStatus != null && _guideStatus!['is_guide'] == true && _guideStatus!['is_approved'] == true) ...[
              // 가이드 전용 메뉴
              _buildMenuSection(
                title: '가이드 관리',
                items: [
                  _MenuTile(
                    icon: Icons.video_library,
                    title: '내 스토리 관리',
                    onTap: () {
                      Navigator.pushNamed(context, '/my-stories');
                    },
                  ),
                  _MenuTile(
                    icon: Icons.people,
                    title: '매칭 관리',
                    subtitle: '받은 매칭 요청',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MatchingManagementScreen(),
                        ),
                      );
                    },
                  ),
                  _MenuTile(
                    icon: Icons.calendar_today,
                    title: '일정 관리',
                    onTap: () {
                      // TODO: 일정 관리 화면
                    },
                  ),
                ],
              ),
            ],
            
            // 일반 사용자 메뉴
            _buildMenuSection(
              title: '여행자 메뉴',
              items: [
                _MenuTile(
                  icon: Icons.bookmark,
                  title: '즐겨찾기',
                  subtitle: '저장한 스토리',
                  onTap: () {
                    Navigator.pushNamed(context, '/bookmarks');
                  },
                ),
                _MenuTile(
                  icon: Icons.chat,
                  title: '내 매칭',
                  subtitle: '신청한 매칭 현황',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MyMatchingsScreen(),
                      ),
                    );
                  },
                ),
                _MenuTile(
                  icon: Icons.schedule,
                  title: '일정 관리',
                  subtitle: '확정된 일정',
                  onTap: () {
                    // TODO: 일정 화면
                  },
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // 로그아웃 버튼
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: OutlinedButton.icon(
                onPressed: () async {
                  await authProvider.logout();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/login',
                      (route) => false,
                    );
                  }
                },
                icon: const Icon(Icons.logout, color: Color(0xFF8B7355)),
                label: const Text('로그아웃'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF8B7355),
                  side: const BorderSide(color: Color(0xFFB8B299)),
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
  
  Widget _buildMenuSection({
    required String title,
    required List<_MenuTile> items,
  }) {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF5D4E37),
              ),
            ),
          ),
          ...items,
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFEDE8D0).withOpacity(0.3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: const Color(0xFF8B7355)),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFFB8B299)),
      onTap: onTap,
    );
  }
}
