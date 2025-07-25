import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/kakao_hash_key.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../constants/api_constants.dart';

class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  String _healthStatus = 'Checking...';
  String _mediaTest = 'Not tested';
  String _storiesTest = 'Not tested';
  String _kakaoHashKey = 'Loading...';
  final String _baseUrl = ApiConstants.baseUrl.replaceFirst('/api/v1', '');

  @override
  void initState() {
    super.initState();
    _runTests();
    _getKakaoHashKey();
  }
  
  Future<void> _getKakaoHashKey() async {
    try {
      final hashKey = await KakaoHashKey.getHashKey();
      setState(() {
        _kakaoHashKey = hashKey ?? 'Failed to get hash key';
      });
    } catch (e) {
      setState(() {
        _kakaoHashKey = 'Error: $e';
      });
    }
  }

  Future<void> _runTests() async {
    await _testHealth();
    await _testMedia();
    await _testStories();
  }

  Future<void> _testHealth() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/health'));
      setState(() {
        _healthStatus = 'Status: ${response.statusCode}\nBody: ${response.body}';
      });
    } catch (e) {
      setState(() {
        _healthStatus = 'Error: $e';
      });
    }
  }

  Future<void> _testMedia() async {
    try {
      final response = await http.get(Uri.parse('${ApiConstants.baseUrl}/stories/test-media'));
      final data = jsonDecode(response.body);
      setState(() {
        _mediaTest = '''
Status: ${response.statusCode}
Stories: ${data['stories_count']} files
Thumbnails: ${data['thumbnails_count']} files
Recent files: ${data['stories_files']?.take(3).join(', ') ?? 'None'}
        ''';
      });
    } catch (e) {
      setState(() {
        _mediaTest = 'Error: $e';
      });
    }
  }

  Future<void> _testStories() async {
    try {
      final response = await http.get(Uri.parse('${ApiConstants.baseUrl}/stories'));
      final data = jsonDecode(response.body);
      setState(() {
        _storiesTest = '''
Status: ${response.statusCode}
Total stories: ${data['total']}
Stories in response: ${data['stories']?.length ?? 0}
        ''';
      });
      
      // 첫 번째 스토리의 URL 확인
      if (data['stories'] != null && data['stories'].isNotEmpty) {
        final firstStory = data['stories'][0];
        setState(() {
          _storiesTest += '''
\nFirst story:
- Title: ${firstStory['title']}
- Media URL: ${firstStory['media_url']}
- Thumbnail URL: ${firstStory['thumbnail_url']}
        ''';
        });
      }
    } catch (e) {
      setState(() {
        _storiesTest = 'Error: $e';
      });
    }
  }

  Future<void> _testImageLoad(String url) async {
    try {
      final fullUrl = url.startsWith('http') ? url : '$_baseUrl$url';
      final response = await http.get(Uri.parse(fullUrl));
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Image Test: $url'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Status: ${response.statusCode}'),
              Text('Content-Type: ${response.headers['content-type']}'),
              Text('Content-Length: ${response.headers['content-length']}'),
              if (response.statusCode == 200)
                Container(
                  height: 200,
                  child: Image.network(
                    fullUrl,
                    errorBuilder: (context, error, stackTrace) {
                      return Text('Image load error: $error');
                    },
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Test failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Screen'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Server Configuration',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text('Base URL: $_baseUrl'),
                    Text('API URL: ${ApiConstants.baseUrl}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.yellow[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kakao Hash Key',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _kakaoHashKey,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ElevatedButton(
                          onPressed: _getKakaoHashKey,
                          child: const Text('Refresh'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _kakaoHashKey));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Hash key copied to clipboard')),
                            );
                          },
                          child: const Text('Copy'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '이 해시 키를 카카오 개발자 콘솔에 등록해주세요.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Health Check',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(_healthStatus),
                    ElevatedButton(
                      onPressed: _testHealth,
                      child: const Text('Retry Health Check'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Media Files Test',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(_mediaTest),
                    ElevatedButton(
                      onPressed: _testMedia,
                      child: const Text('Retry Media Test'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stories API Test',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(_storiesTest),
                    ElevatedButton(
                      onPressed: _testStories,
                      child: const Text('Retry Stories Test'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Test Specific Image URL',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      decoration: const InputDecoration(
                        hintText: '/uploads/thumbnails/image.jpg',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _testImageLoad,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
