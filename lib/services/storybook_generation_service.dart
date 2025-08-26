import 'dart:io';
import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../services/auth_service.dart';

class StorybookGenerationService {
  final Dio _dio = Dio();
  final AuthService _authService = AuthService();

  StorybookGenerationService() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _authService.getAccessToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }

  Future<Map<String, dynamic>> generateStorybook({
    required String title,
    required String inputType,
    String? textContent,
    required String imageStyle,
    String? characterDescription,
    File? audioFile,
    bool? isVoiceApplied,
    File? characterImage,
  }) async {
    try {
      FormData formData = FormData.fromMap({
        'title':title,
        'input_type': inputType,
        'image_style': imageStyle,
        'voice_apply': (isVoiceApplied ?? false).toString(),
      });

      if (textContent != null) {
        formData.fields.add(MapEntry('text_content', textContent));
      }

      if (characterDescription != null) {
        formData.fields.add(MapEntry('character_description', characterDescription));
      }

      if (audioFile != null) {
        formData.files.add(MapEntry(
          'audio_file',
          await MultipartFile.fromFile(audioFile.path),
        ));
      }

      if (characterImage != null) {
        formData.files.add(MapEntry(
          'character_image',
          await MultipartFile.fromFile(characterImage.path),
        ));
      }

      final response = await _dio.post(
        '${ApiConstants.videoBaseUrl}${ApiConstants.storybookGenerate}',
        data: formData,
      );

      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Failed to generate storybook');
      }
    } catch (e) {
      print('Error generating storybook: $e');
      throw e;
    }
  }

  Future<Map<String, dynamic>> getGenerationStatus(String generationId) async {
    try {
      final response = await _dio.get(
        '${ApiConstants.videoBaseUrl}${ApiConstants.storybookStatus}/$generationId',
      );

      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Failed to get generation status');
      }
    } catch (e) {
      print('Error getting generation status: $e');
      throw e;
    }
  }
}
