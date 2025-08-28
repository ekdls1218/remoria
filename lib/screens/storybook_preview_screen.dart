import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:provider/provider.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:permission_handler/permission_handler.dart';
import '../constants/api_constants.dart';
import '../providers/auth_provider.dart';
import '../services/story_service.dart';
import 'dart:io';

class StorybookPreviewScreen extends StatefulWidget {
  final String? videoUrl;
  final String generationId;
  final Map<String, dynamic>? metadata;

  const StorybookPreviewScreen({
    Key? key,
    required this.videoUrl,
    required this.generationId,
    this.metadata,
  }) : super(key: key);

  @override
  _StorybookPreviewScreenState createState() => _StorybookPreviewScreenState();
}

class _StorybookPreviewScreenState extends State<StorybookPreviewScreen> {
  VideoPlayerController? _controller;
  final StoryService _storyService = StoryService();
  bool _isLoading = true;
  bool _isSaving = false;

  Future<void> _togglePlayPause() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (c.value.isPlaying) {
      await c.pause();
    } else {
      await c.play();
    }
    if (mounted) setState(() {}); // 아이콘/상태 갱신용 (UI 없지만 안전)
  }

  @override
  void initState() {
    super.initState();
    if (widget.videoUrl != null) {
      _initializeVideo();
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _initializeVideo() async {
    if (widget.videoUrl == null) return;

    final fullUrl = '${ApiConstants.videoBaseUrl}${widget.videoUrl}';
    print('Loading video from: $fullUrl');

    _controller = VideoPlayerController.network(fullUrl);
    
    try {
      await _controller!.initialize();
      await _controller!.setLooping(true);
      await _controller!.play();
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('Error initializing video: $e');
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('비디오 로드 실패: $e')),
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _regenerate() async {
    // 재생성 로직
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('스토리북을 다시 생성해주세요')),
    );
  }

  Future<void> _save() async {
    if (widget.videoUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('저장할 비디오가 없습니다')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // 권한 확인 및 요청
      bool hasPermission = false;
      
      if (Platform.isAndroid) {
        final deviceInfo = await Permission.phone.status;
        if (await Permission.storage.isGranted) {
          hasPermission = true;
        } else if (await Permission.photos.isGranted) {
          hasPermission = true;
        } else {
          // Android 13 이상
          if (await Permission.photos.request().isGranted) {
            hasPermission = true;
          }
          // Android 13 미만
          else if (await Permission.storage.request().isGranted) {
            hasPermission = true;
          }
        }
      } else if (Platform.isIOS) {
        if (await Permission.photos.isGranted) {
          hasPermission = true;
        } else {
          final status = await Permission.photos.request();
          hasPermission = status.isGranted;
        }
      }
      
      if (!hasPermission) {
        throw Exception('갤러리 접근 권한이 필요합니다');
      }
      
      // 비디오 URL 생성
      final fullUrl = '${ApiConstants.videoBaseUrl}${widget.videoUrl}';
      print('Saving video from URL: $fullUrl');
      
      // 갤러리에 저장
      final result = await GallerySaver.saveVideo(
        fullUrl,
        albumName: 'Story Book',
      );
      
      if (result == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('갤러리에 저장되었습니다 🎉'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        
        // 저장 성공 후 약간의 딜레이를 두고 화면 닫기
        await Future.delayed(const Duration(seconds: 1));
        
        if (mounted) {
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      } else {
        throw Exception('갤러리 저장 실패');
      }
    } catch (e) {
      print('Error saving to gallery: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('저장 실패: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _upload() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;
    
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그인이 필요합니다')),
      );
      return;
    }

    // TODO: 가이드 여부 확인 로직 필요
    // 임시로 모든 사용자에게 업로드 허용
    setState(() {
      _isSaving = true;
    });

    try {
      // 업로드 로직 구현
      await Future.delayed(const Duration(seconds: 2)); // 시뮬레이션
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('업로드되었습니다')),
      );
      
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('업로드 실패: $e')),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        top: false,
        bottom: true,
        child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black,
          leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.close,
                // color: Color(0xFF4A4A4A),
                color: Colors.white,
              )
          ),
          title: const Text(
            '이야기 미리보기',
            style: TextStyle(
              // color: Color(0xFF4A4A4A),
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          centerTitle: true,
          elevation: 0, // 그림자 제거
        ),
        body: Column(
          children: [
            // 비디오 플레이어 영역
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : widget.videoUrl == null
                      ? const Center(
                          child: Text(
                            '비디오를 사용할 수 없습니다',
                            style: TextStyle(fontSize: 16),
                          ),
                        )
                      : _controller != null && _controller!.value.isInitialized
                          ? Container(
                            padding: const EdgeInsets.only(top: 8),
                            color: Colors.black,
                            child: Center(
                                child: AspectRatio(
                                  aspectRatio: _controller!.value.aspectRatio,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque, // 빈 공간 탭도 인식
                                    onTap: _togglePlayPause,
                                    child: VideoPlayer(_controller!),
                                  )
                                  ,
                                ),
                              ),
                          )
                          : const Center(
                              child: CircularProgressIndicator(),
                            ),
            ),

            // // 메타데이터 표시 (디버그용)
            // if (widget.metadata != null)
            //   Container(
            //     padding: const EdgeInsets.all(16),
            //     child: Column(
            //       crossAxisAlignment: CrossAxisAlignment.start,
            //       children: [
            //         Text('입력 방식: ${widget.metadata!['input_type']}'),
            //         Text('이미지 스타일: ${widget.metadata!['image_style']}'),
            //         if (widget.metadata!['has_character_image'] == true)
            //           const Text('캐릭터 이미지: 있음'),
            //         if (widget.metadata!['has_character_description'] == true)
            //           const Text('캐릭터 설명: 있음'),
            //       ],
            //     ),
            //   ),

            // 액션 버튼들
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.black,
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _regenerate,
                      icon: const Icon(Icons.refresh),
                      label: const Text(
                          '재생성',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            letterSpacing: 2
                          ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Color(0xFFFE7B29),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide( // ✅ 테두리 색 & 두께
                          color: Color(0xFFFE7B29), // 원하는 색상
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _save,
                      icon: const Icon(Icons.save),
                      label: const Text(
                          '저장',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            letterSpacing: 2
                          ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFFE7B29),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  // const SizedBox(width: 8),
                  // Expanded(
                  //   child: ElevatedButton.icon(
                  //     onPressed: _isSaving ? null : _upload,
                  //     icon: const Icon(Icons.upload),
                  //     label: const Text(
                  //         '업로드',
                  //         style: TextStyle(
                  //           fontWeight: FontWeight.w700,
                  //           fontSize: 14,
                  //           letterSpacing: 2
                  //         ),
                  //     ),
                  //     style: ElevatedButton.styleFrom(
                  //       backgroundColor: Color(0xFFFE7B29),
                  //       foregroundColor: Colors.white,
                  //       padding: const EdgeInsets.symmetric(vertical: 12),
                  //     ),
                  //   ),
                  // ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
