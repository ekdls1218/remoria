import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../providers/region_provider.dart';
import '../providers/story_provider.dart';
import '../models/story.dart';
import '../models/simple_region.dart';
import '../services/story_service.dart';
import 'create_region_selection_screen.dart';

class GuideStoryCreateScreen extends StatefulWidget {
  const GuideStoryCreateScreen({super.key});

  @override
  State<GuideStoryCreateScreen> createState() => _GuideStoryCreateScreenState();
}

class _GuideStoryCreateScreenState extends State<GuideStoryCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _categoryController = TextEditingController();
  final _imagePicker = ImagePicker();
  final _storyService = StoryService();
  
  File? _selectedFile;
  MediaType? _mediaType;
  SimpleRegion? _selectedRegion;
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _pickMedia(ImageSource source, MediaType type) async {
    try {
      XFile? file;
      if (type == MediaType.video) {
        file = await _imagePicker.pickVideo(source: source);
      } else {
        file = await _imagePicker.pickImage(source: source);
      }
      
      if (file != null) {
        setState(() {
          _selectedFile = File(file!.path);
          _mediaType = type;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('파일 선택 실패: $e')),
      );
    }
  }

  Future<void> _selectRegion() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateRegionSelectionScreen(),
      ),
    );
    
    // Provider에서 선택된 지역 가져오기
    if (mounted) {
      final regionProvider = context.read<RegionProvider>();
      setState(() {
        _selectedRegion = regionProvider.selectedCreateRegion;
      });
    }
  }



  Future<void> _submitStory() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('미디어 파일을 선택해주세요')),
      );
      return;
    }
    if (_selectedRegion == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('지역을 선택해주세요')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 파일 업로드
      debugPrint('스토리 생성 시작: 파일 업로드');
      final uploadResult = await _storyService.uploadMedia(_selectedFile!);
      if (uploadResult == null) {
        throw Exception('파일 업로드 실패');
      }
      
      debugPrint('파일 업로드 성공: $uploadResult');

      // 스토리 생성
      final success = await _storyService.createStory(
        title: _titleController.text,
        content: _contentController.text,
        mediaType: _mediaType!,
        mediaUrl: uploadResult['media_url'],
        thumbnailUrl: uploadResult['thumbnail_url'],
        category: _categoryController.text.isNotEmpty ? _categoryController.text : null,
        regionName: _selectedRegion!.name, // 지역 이름 전달
        region1: _selectedRegion!.parentName, // 큰 지역 (수도권, 강원 등)
        region2: _selectedRegion!.name, // 세부 도시
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('스토리가 성공적으로 생성되었습니다'),
              backgroundColor: Colors.green,
            ),
          );
          // 스토리 목록 새로고침
          context.read<StoryProvider>().loadStories();
          // 홈 화면의 첫 번째 탭(스토리)으로 이동
          Navigator.of(context).popUntil((route) => route.isFirst);
        } else {
          throw Exception('스토리 생성 실패');
        }
      }
    } catch (e) {
      debugPrint('스토리 생성 오류: $e');
      if (mounted) {
        // 사용자 친화적인 오류 메시지
        String errorMessage = e.toString();
        if (errorMessage.contains('401') || errorMessage.contains('authentication')) {
          errorMessage = '로그인이 만료되었습니다. 다시 로그인해주세요.';
        } else if (errorMessage.contains('파일 업로드')) {
          errorMessage = '파일 업로드에 실패했습니다. 다시 시도해주세요.';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
          ),
        );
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('스토리 생성'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 미디어 선택
              const Text(
                '미디어 선택',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              
              if (_selectedFile == null) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickMedia(ImageSource.gallery, MediaType.image),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('이미지'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickMedia(ImageSource.gallery, MediaType.video),
                        icon: const Icon(Icons.video_library),
                        label: const Text('동영상'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickMedia(ImageSource.camera, MediaType.image),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('사진 촬영'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickMedia(ImageSource.camera, MediaType.video),
                        icon: const Icon(Icons.videocam),
                        label: const Text('동영상 촬영'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Stack(
                  children: [
                    Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _mediaType == MediaType.image
                            ? Image.file(
                                _selectedFile!,
                                fit: BoxFit.cover,
                              )
                            : const Center(
                                child: Icon(
                                  Icons.videocam,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                              ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton(
                        onPressed: () {
                          setState(() {
                            _selectedFile = null;
                            _mediaType = null;
                          });
                        },
                        icon: const Icon(Icons.close),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              
              const SizedBox(height: 24),
              
              // 제목
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: '제목',
                  hintText: '스토리 제목을 입력하세요',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '제목을 입력해주세요';
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 16),
              
              // 내용
              TextFormField(
                controller: _contentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: '내용',
                  hintText: '스토리 내용을 입력하세요',
                  border: OutlineInputBorder(),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // 지역 선택
              const Text(
                '지역 선택',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              
              InkWell(
                onTap: _selectRegion,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedRegion?.displayName ?? '지역을 선택하세요',
                        style: TextStyle(
                          fontSize: 16,
                          color: _selectedRegion != null 
                              ? Colors.black87 
                              : Colors.grey[600],
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // 카테고리
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: '카테고리 (선택)',
                  hintText: '예: 맛집, 관광지, 액티비티',
                  border: OutlineInputBorder(),
                ),
              ),
              
              const SizedBox(height: 32),
              
              // 제출 버튼
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitStory,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          '스토리 생성',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
