class ApiConstants {
  // FastAPI 서버 URL
  static const String baseUrl = 'http://10.62.197.141:8005/api/v1'; // Android 에뮬레이터
  // static const String baseUrl = 'http://localhost:8000/api/v1'; // iOS 시뮬레이터
  // static const String baseUrl = 'https://your-domain.com/api/v1'; // 프로덕션
  
  // WebSocket URL
  static const String wsUrl = 'http://10.62.197.141:8005/api/v1'; // Android 에뮬레이터
  // static const String wsUrl = 'http://localhost:8000/api/v1'; // iOS 시뮬레이터
  // static const String wsUrl = 'https://your-domain.com/api/v1'; // 프로덕션
  
  // API 엔드포인트
  static const String kakaoLogin = '/auth/kakao/login';
  static const String refreshToken = '/auth/refresh';
  static const String userProfile = '/users/profile';
}

