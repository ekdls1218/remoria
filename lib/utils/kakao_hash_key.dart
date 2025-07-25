import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

class KakaoHashKey {
  static const platform = MethodChannel('com.example.story_book/kakao_hash');
  
  static Future<String?> getHashKey() async {
    try {
      final String hashKey = await platform.invokeMethod('getHashKey');
      return hashKey;
    } on PlatformException catch (e) {
      debugPrint("Failed to get hash key: '${e.message}'.");
      return null;
    }
  }
}
