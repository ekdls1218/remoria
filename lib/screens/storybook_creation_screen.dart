import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../services/storybook_generation_service.dart';
import '../providers/auth_provider.dart';
import 'storybook_preview_screen.dart';

class StorybookCreationScreen extends StatefulWidget {
  const StorybookCreationScreen({Key? key}) : super(key: key);

  @override
  _StorybookCreationScreenState createState() => _StorybookCreationScreenState();
}

class _StorybookCreationScreenState extends State<StorybookCreationScreen> {
  final StorybookGenerationService _generationService = StorybookGenerationService();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _characterController = TextEditingController();

  String _inputType = 'text'; // text, audio_upload, audio_record
  String _imageStyle = 'pixar'; // pixar, cyberpunk, ghibli

  File? _audioFile;
  File? _characterImage;

  bool _isLoading = false;

  // 녹음 관련 상태
  bool _isRecording = false;

  // 목소리 적용 상태
  bool _isVoiceApplied = false;

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    _characterController.dispose();
    super.dispose();
  }

  //오디오 파일 경로 정리
  String extractFileNameWithoutExtension(String path) {
    String name = path.split('/').last.replaceAll('\'', '').trim();
    return name;
  }

  Future<void> _pickAudioFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _audioFile = File(result.files.single.path!);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('파일 선택 실패: $e')),
      );
    }
  }

  Future<void> _removeAudioFile() async {
    setState(() => _audioFile = null);
  }

  Future<void> _toggleVoiceNarration() async {
    setState(() => _isVoiceApplied = !_isVoiceApplied);
  }

  Future<void> _pickCharacterImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _characterImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _removeCharacterImage() async {
    setState(() => _characterImage = null);
  }

  Future<void> _startRecording() async {
    setState(() {
      _isRecording = true;
    });
    // 실제 녹음 로직 구현 필요
    // flutter_sound 패키지 사용 권장
  }

  Future<void> _stopRecording() async {
    setState(() {
      _isRecording = false;
      _audioFile = File('recorded_audio.mp3'); // 실제로는 녹음된 파일 경로
    });
  }

  Future<void> _generateStorybook() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('제목을 입력해주세요')),
      );
      return;
    }

    if (_inputType == 'text' && _textController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('텍스트를 입력해주세요')),
      );
      return;
    }

    if (_inputType != 'text' && _audioFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('오디오 파일을 선택해주세요')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _generationService.generateStorybook(
        title: _titleController.text,
        inputType: _inputType,
        textContent: _inputType == 'text' ? _textController.text : null,
        imageStyle: _imageStyle,
        characterDescription: _characterController.text.isNotEmpty ? _characterController.text : null,
        audioFile: _audioFile,
        isVoiceApplied: _isVoiceApplied,
        characterImage: _characterImage,
      );

      if (result['status'] == 'success') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StorybookPreviewScreen(
              videoUrl: result['video_url'],
              generationId: result['generation_id'],
              metadata: result['metadata'],
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('생성 실패: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
            '스토리 북 생성',
          style: TextStyle(
            color: Color(0xFF4A4A4A),
            fontWeight: FontWeight.w800,
            fontSize: 20,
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
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          // mainAxisAlignment: MainAxisAlignment.start,

          children: [
            // 입력 방식 선택
            const Text(
              '스토리 제목 입력하기',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF4A4A4A)),
            ),
            const SizedBox(height: 12),
            _buildeInputTitle(),
            const SizedBox(height: 24),
            
            const Text(
              '이야기 입력하기',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF4A4A4A)),
            ),
            const SizedBox(height: 12),
            _buildInputTypeSelection(),
            const SizedBox(height: 24),

            // 선택된 입력 방식에 따른 UI
            _buildInputInterface(),
            const SizedBox(height: 24),

            // 이미지 스타일 선택
            const Text(
              '영상 분위기 고르기',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF4A4A4A)),
            ),
            const SizedBox(height: 12),
            _buildImageStyleSelection(),
            const SizedBox(height: 24),

            // 사용자 사진 등장인물 옵션
            const Text(
              '주인공 얼굴 설정하기(선택)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF4A4A4A)),
            ),
            const SizedBox(height: 12),
            _buildCharacterOption(),
            const SizedBox(height: 32),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1), // 그림자 색
                blurRadius: 5,  // 번짐 정도
                spreadRadius: 0,
                offset: const Offset(0, -1), // 위쪽(-y)으로 그림자
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: SizedBox( // 생성 버튼
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _generateStorybook,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFFE7B29),
                foregroundColor: Colors.white
              ),
              child: const Text(
                '스토리북 생성',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildeInputTitle() {
    return TextField(
      controller: _titleController,
      maxLines: 1,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: const InputDecoration(
        hintText:'제목을 입력하세요.',
        hintStyle: TextStyle(
          color: Color(0xFF767676),
          fontSize: 16,
        ),
        border: OutlineInputBorder(),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Color(0xFF767676),
          ),
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
      ),
    );
  }

  Widget _buildInputTypeSelection() {
    final options = const [
      ['text', '텍스트'],
      ['audio_upload', '녹음'],
      ['audio_record', '직접 녹음']
    ];

    return Wrap(
      spacing: 8,
      children: options.map((o) {
        final id = o[0]!, label = o[1]!;
        final selected = _inputType == id;
        return ChoiceChip(
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => setState(() => _inputType = id),
            shape: const StadiumBorder(),
            side: BorderSide(
              color: Color(0xFFFE7B29),
              width: 1,
            ),
            selectedColor: Color(0xFFFE7B29),
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: selected? Colors.white : Color(0xFF767676)
            ),
        );
      }).toList(),
    );
  }

  Widget _buildInputInterface() {
    switch (_inputType) {
      case 'text':
        return TextField(
          controller: _textController,
          maxLines: 5,
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
          decoration: const InputDecoration(
            hintText:'스토리를 입력하세요.',
            hintStyle: TextStyle(
              color: Color(0xFF767676),
              fontSize: 16,
            ),
            border: OutlineInputBorder(),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF767676),
              ),
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
          ),
        );

      case 'audio_upload':
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              _audioFile != null ?
              Text(
                extractFileNameWithoutExtension("$_audioFile"),
                style: TextStyle(
                    color: Color(0xFF4A4A4A)
                ),
              ) :
              Icon(
                Icons.drive_folder_upload,
                size: 48,
                color: Colors.grey,
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _audioFile != null ? _removeAudioFile : _pickAudioFile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white
                ),
                child: Text(
                    _audioFile != null ? '삭제' : '파일 선택',
                    style: TextStyle(
                      fontWeight: FontWeight.w700
                    ),
                ),
              ),
              const SizedBox(height: 16),
              _buildUseVoiceToggleButton()
            ],
          ),
        );

      case 'audio_record':
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(
                _isRecording ? Icons.settings_voice : Icons.record_voice_over,
                size: 48,
                color: Colors.grey,
              ),
              const SizedBox(height: 8),
              Text(
                _isRecording ? '녹음 중...' : (_audioFile != null ? '녹음 완료' : '버튼을 눌러 녹음하세요'),
                style: TextStyle(
                  color: _isRecording ? Colors.red : Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _isRecording ? _stopRecording : _startRecording,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isRecording ? Colors.red : null,
                ),
                child: Text(_isRecording ? '녹음 중지' : '녹음 시작'),
              ),
              const SizedBox(height: 16),
              _buildUseVoiceToggleButton()
            ],
          ),
        );

      default:
        return Container();
    }
  }

  Widget _buildImageStyleSelection() {
    final options = const [
      (id: 'ghibli', img: 'assets/images/test_img1.png'),
      (id: 'pixar', img: 'assets/images/test_img2.png'),
      (id: 'sunjeong', img: 'assets/images/test_img3.png'),
    ];
    return GridView.count(
      shrinkWrap: true, // 부모 스크롤 안에서 내 크기 만큼만 레이아웃
      physics: const NeverScrollableScrollPhysics(), // 그리드 자체 스크롤 비활성화
      crossAxisCount: 3, // 3열 고정
      mainAxisSpacing: 12, // 행 간격
      crossAxisSpacing: 12, // 열 간격
      childAspectRatio: 0.95,  // 정사각 이미지만 쓰면 1.0, 지금은 세로가 살짝 더 큼
      children: options.map((opt) {
        final selected = _imageStyle == opt.id;
        const radius = 10.0;
        const highlight = Color(0xFFFE7B29); // 테두리 색
        return GestureDetector(
          onTapDown: (_) => setState(() => _imageStyle = opt.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 0), // 테두리 애니메이션 시간
            decoration: BoxDecoration( // 카드 스타일
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: selected ? highlight : Colors.transparent,
                width: 4,
              ),
            ),
            // 둥근 모서리로 이미지까지 클리핑
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5.0),
              child: Image(
                image: AssetImage(opt.img),
                fit: BoxFit.cover,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCharacterOption() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        if (_characterImage != null) // 사진 선택 후
          Container(
            height: 80,
            width: 80,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    _characterImage!,
                    fit: BoxFit.cover,
                    height: 80,
                    width: 80,
                  ),
                ),
                Positioned(
                    top: -8,
                    right: -8,
                    child: GestureDetector(
                      onTap: _removeCharacterImage,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                        color: const Color(0xFF767676),
                        shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.close,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ),
              ],
            ),
          )
        else
          Container( // 사진 선택 전
            height: 90,
            width: 90,
            child: TextButton(
              onPressed:  _pickCharacterImage,
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFFCCCCCC),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10), // 둥근 모서리
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 50,
                    color: Color(0xFF4A4D51),
                  ),
                  SizedBox(height: 4),
                  Text('사진 업로드', style: TextStyle(color: Color(0xFF767676), fontSize: 10)),
                ],
              ),
            ),
          ),
        const SizedBox(width: 14),
        Expanded(
          child: TextField( // 등장인물 설정 Text
            controller: _characterController,
            maxLines: 3,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            decoration: const InputDecoration(
              hintText: '인물의 이름을 입력해주세요.',
              hintStyle: TextStyle(
                color: Color(0xFF767676),
                fontSize: 14,
              ),
              alignLabelWithHint: true, // hint를 위쪽 정렬
              contentPadding: EdgeInsets.only(
                left: 12,   // 좌측 여백
                top: 8,     // 위쪽 여백
                right: 12,
                bottom: 8,
              ),
              border: OutlineInputBorder(),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF767676),
                ),
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUseVoiceToggleButton() {
    return GestureDetector(
      onTap: _toggleVoiceNarration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isVoiceApplied ? Theme.of(context).primaryColor : Color(0xFFCCCCCC),
            ),
            padding: const EdgeInsets.all(4),
            child: Icon(
                  Icons.done_rounded,
                  color: Colors.white,
                  size: 18,
              ),
          ),
          const SizedBox(width: 8),
          Text(
            "목소리 적용하기",
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Color(0xFF4A4A4A)
            ),
          ),
        ],
      ),
    );

  }
}