import 'package:flutter/material.dart';

class NetworkImageHelper {
  static Widget loadImage({
    required String url,
    BoxFit fit = BoxFit.cover,
    double? width,
    double? height,
    Widget? errorWidget,
    Widget? loadingWidget,
  }) {
    // URL 검증
    if (url.isEmpty) {
      return errorWidget ?? _buildDefaultError();
    }

    return Image.network(
      url,
      fit: fit,
      width: width,
      height: height,
      headers: const {
        'Connection': 'keep-alive',
        'Cache-Control': 'max-age=3600',
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        
        return loadingWidget ?? Center(
          child: CircularProgressIndicator(
            value: loadingProgress.expectedTotalBytes != null
                ? loadingProgress.cumulativeBytesLoaded /
                    loadingProgress.expectedTotalBytes!
                : null,
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Image loading error: $error');
        debugPrint('Failed URL: $url');
        return errorWidget ?? _buildDefaultError();
      },
    );
  }

  static Widget _buildDefaultError() {
    return Container(
      color: Colors.grey[900],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.broken_image,
            color: Colors.grey[600],
            size: 60,
          ),
          const SizedBox(height: 8),
          Text(
            '이미지를 불러올 수 없습니다',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
