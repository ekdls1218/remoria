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
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _characterController = TextEditingController();
  
  String _inputType = 'text'; // text, audio_upload, audio_record
  String _imageStyle = 'pixar'; // pixar, cyberpunk, ghibli
  
  File? _audioFile;
  File? _characterImage;
  
  bool _isLoading = false;
  
  // 녹음 관련 상태
  bool _isRecording = false;
  
  @override
  void dispose() {
    _textController.dispose();
    _characterController.dispose();
    super.dispose();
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
  
  Future<void> _pickCharacterImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile != null) {
      setState(() {
        _characterImage = File(pickedFile.path);
      });
    }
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
        inputType: _inputType,
        textContent: _inputType == 'text' ? _textController.text : null,
        imageStyle: _imageStyle,
        characterDescription: _characterController.text.isNotEmpty ? _characterController.text : null,
        audioFile: _audioFile,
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
        title: const Text('스토리북 만들기'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 입력 방식 선택
                  const Text(
                    '스토리 내용 입력 방식',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildInputTypeSelection(),
                  const SizedBox(height: 24),
                  
                  // 선택된 입력 방식에 따른 UI
                  _buildInputInterface(),
                  const SizedBox(height: 24),
                  
                  // 이미지 스타일 선택
                  const Text(
                    '이미지 컨셉 선택',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildImageStyleSelection(),
                  const SizedBox(height: 24),
                  
                  // 사용자 사진 등장인물 옵션
                  const Text(
                    '등장인물 설정 (선택사항)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildCharacterOption(),
                  const SizedBox(height: 32),
                  
                  // 생성 버튼
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _generateStorybook,
                      child: const Text(
                        '스토리북 생성',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
  
  Widget _buildInputTypeSelection() {
    return Column(
      children: [
        RadioListTile<String>(
          title: const Text('✏️ 텍스트 입력'),
          value: 'text',
          groupValue: _inputType,
          onChanged: (value) {
            setState(() {
              _inputType = value!;
              _audioFile = null;
            });
          },
        ),
        RadioListTile<String>(
          title: const Text('🎙️ 녹음 업로드'),
          value: 'audio_upload',
          groupValue: _inputType,
          onChanged: (value) {
            setState(() {
              _inputType = value!;
            });
          },
        ),
        RadioListTile<String>(
          title: const Text('📢 즉석 녹음'),
          value: 'audio_record',
          groupValue: _inputType,
          onChanged: (value) {
            setState(() {
              _inputType = value!;
            });
          },
        ),
      ],
    );
  }
  
  Widget _buildInputInterface() {
    switch (_inputType) {
      case 'text':
        return TextField(
          controller: _textController,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: '스토리 내용을 입력하세요...',
            border: OutlineInputBorder(),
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
              Icon(
                Icons.audio_file,
                size: 48,
                color: _audioFile != null ? Colors.blue : Colors.grey,
              ),
              const SizedBox(height: 8),
              Text(
                _audioFile != null ? '오디오 파일 선택됨' : '오디오 파일을 선택하세요',
                style: TextStyle(
                  color: _audioFile != null ? Colors.blue : Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _pickAudioFile,
                child: const Text('파일 선택'),
              ),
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
                _isRecording ? Icons.mic : Icons.mic_none,
                size: 48,
                color: _isRecording ? Colors.red : Colors.grey,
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
            ],
          ),
        );
        
      default:
        return Container();
    }
  }
  
  Widget _buildImageStyleSelection() {
    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('픽사 스타일'),
          selected: _imageStyle == 'pixar',
          onSelected: (selected) {
            setState(() {
              _imageStyle = 'pixar';
            });
          },
        ),
        ChoiceChip(
          label: const Text('사이버펑크 스타일'),
          selected: _imageStyle == 'cyberpunk',
          onSelected: (selected) {
            setState(() {
              _imageStyle = 'cyberpunk';
            });
          },
        ),
        ChoiceChip(
          label: const Text('지브리 스타일'),
          selected: _imageStyle == 'ghibli',
          onSelected: (selected) {
            setState(() {
              _imageStyle = 'ghibli';
            });
          },
        ),
      ],
    );
  }
  
  Widget _buildCharacterOption() {
    return Column(
      children: [
        if (_characterImage != null)
          Container(
            height: 100,
            width: 100,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              image: DecorationImage(
                image: FileImage(_characterImage!),
                fit: BoxFit.cover,
              ),
            ),
          )
        else
          Container(
            height: 100,
            width: 100,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.person_add, size: 48, color: Colors.grey),
          ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _pickCharacterImage,
          child: const Text('사진 업로드'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _characterController,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: '등장인물 설명 (예: 갈색 머리의 활발한 소녀)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}
