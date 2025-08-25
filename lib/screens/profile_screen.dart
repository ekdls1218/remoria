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
      backgroundColor: const Color(0xFFF5F5F5),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 프로필 정보
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
                borderRadius: BorderRadius.circular(10)
              ),
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: ListTile(
                leading: Container(
                      width: 60,
                      height: 60,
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
                                  fontSize: 16,
                                  color: Color(0xFF8B7355),
                                ),
                              )
                            : null,
                      ),
                ),
                title: Text(
                          user.nickname,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                ),
                subtitle: Text(
                          '기본 정보 보기',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF767676),
                          ),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFFB8B299)),
              ),
            ),

            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                  borderRadius: BorderRadius.circular(10)
              ),
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: ListTile(
                title: Text(
                  '가이드 정보',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '스토리를 업로드 해보세요',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF767676),
                  ),
                ),
                trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFFB8B299)),
                onTap: () async {
                  // TODO: 가이드 신청 화면으로 이동
                  final result = await Navigator.pushNamed(
                    context,
                    '/guide-apply',
                  );

                  if (result == true) {
                    _loadGuideStatus();
                  }
                },
              ),
            ),

            
            // 메뉴 목록
            if (_guideStatus != null && _guideStatus!['is_guide'] == true && _guideStatus!['is_approved'] == true) ...[
              // 가이드 전용 메뉴
              _buildMenuSection(
                title: '가이드 메뉴',
                items: [
                  _MenuTile(
                    title: '스토리 관리',
                    onTap: () {
                      Navigator.pushNamed(context, '/my-stories');
                    },
                  ),
                  _MenuTile(
                    title: '매칭 관리',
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
              title: '사용자 메뉴',
              items: [
                _MenuTile(
                  title: '즐겨찾기',
                  onTap: () {
                    Navigator.pushNamed(context, '/bookmarks');
                  },
                ),
                _MenuTile(
                  title: '내 매칭',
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
                  title: '일정 관리',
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
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
          borderRadius: BorderRadius.circular(10)
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF4A4A4A),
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
  final String title;
  final VoidCallback onTap;

  const _MenuTile({
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFFB8B299)),
      onTap: onTap,
    );
  }
}
