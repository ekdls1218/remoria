import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/user_service.dart';

class GuideApplyScreen extends StatefulWidget {
  const GuideApplyScreen({super.key});

  @override
  State<GuideApplyScreen> createState() => _GuideApplyScreenState();
}

class _GuideApplyScreenState extends State<GuideApplyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bioController = TextEditingController();
  final _userService = UserService();
  bool _isLoading = false;
  String? _selectedRegion;
  final _regions = const ['서울/경기', '강원', '충청', '전라', '경상', '제주'];

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;

    _formKey.currentState!.save();

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _userService.applyForGuide(_bioController.text, _selectedRegion!);
      
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('가이드 신청이 완료되었습니다. 승인을 기다려주세요.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('가이드 신청에 실패했습니다. 다시 시도해주세요.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.close,
              color: Color(0xFF4A4A4A),
            )
        ),
        title: const Text(
            '가이드 신청',
          style: TextStyle(
            color: Color(0xFF4A4A4A),
            fontWeight: FontWeight.w700
          ),
        ),
        centerTitle: true,
        elevation: 0, // 그림자 제거
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: Colors.black.withOpacity(0.1), // 밑줄 색
            height: 1,
          ),
        ),
      ),
      body:SafeArea(
          top: false,
          bottom: true,
          child: GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus(); // 빈 화면 터치 시 포커스 해제 및 키보드 닫기
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 안내 문구
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Color(0xFFFFF0BD),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Color(0xFFFAD75E),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Theme.of(context).primaryColor,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                '가이드 신청 안내',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '• 가이드로 승인되면 스토리를 생성할 수 있습니다\n'
                                '• 여행자들과 매칭을 통해 가이드 서비스를 제공할 수 있습니다\n'
                                '• 승인까지 최대 48시간이 소요될 수 있습니다',
                            style: TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF4A4A4A)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // 현재 사용자 정보
                    const Text(
                      '신청자 정보',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4A4A4A),
                      ),
                    ),
                    const SizedBox(height: 16),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 30,
                        backgroundImage: user?.profileImage != null
                            ? NetworkImage(user!.profileImage!)
                            : null,
                        child: user?.profileImage == null
                            ? Text(user?.nickname[0] ?? '')
                            : null,
                      ),
                      title: Text(user?.nickname ?? ''),
                      subtitle: Text(user?.email ?? ''),
                    ),

                    const SizedBox(height: 16),

                    // 가이드 지역 선택
                    const Text(
                      '지역 선택',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4A4A4A),
                      ),
                    ),
                    const SizedBox(height: 8),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      width: 180,
                      decoration: BoxDecoration(
                        color: Color(0xFFF4F4F4), // 배경색
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Color(0xFFC0C0C0)),
                      ),
                      child: DropdownButtonFormField<String>(
                        value: _selectedRegion,
                        items: _regions.map((region) => DropdownMenuItem(
                          value: region,
                          child: Text(region),
                        )).toList(),
                        hint: const Text('지역을 선택하세요'),
                        onChanged: (value) {
                          setState(() {
                            _selectedRegion = value;
                          });
                        },
                        onSaved:    (v) => _selectedRegion = v,
                        validator:  (v) => v == null ? '지역을 선택해주세요' : null,
                        dropdownColor: Colors.white, // 드롭다운 펼쳤을 때 배경색
                        icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF4A4A4A)), // 우측 화살표 아이콘
                        style: const TextStyle( // 선택된 값의 텍스트 스타일
                          color: Color(0xFF4A4A4A),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none, // 밑줄 제거
                          enabledBorder: InputBorder.none, // 선택 전에도 없음
                          focusedBorder: InputBorder.none, // 포커스 시에도 없음
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // 자기소개
                    const Text(
                      '가이드 소개',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4A4A4A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '여행자들에게 자신을 소개해주세요',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _bioController,
                      maxLines: 5,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText: '예) 제주도에서 10년째 살고 있는 로컬 가이드입니다. '
                            '숨겨진 명소와 맛집을 소개해드립니다.',
                        hintStyle: TextStyle(
                            color: Color(0xFFB6B6B6)
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return '자기소개를 입력해주세요';
                        }
                        if (value.trim().length < 50) {
                          return '최소 50자 이상 입력해주세요';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 32),

                    // 신청 버튼
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submitApplication,
                        style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            backgroundColor: Color(0xFFFE7B29)
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text(
                          '가이드 신청하기',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ))


    );
  }
}
