class ApiConstants {
  // FastAPI 서버 URL
  static const String baseUrl = 'http://10.104.196.64:8005/api/v1'; // Android 에뮬레이터
  // static const String baseUrl = 'http://localhost:8000/api/v1'; // iOS 시뮬레이터
  // static const String baseUrl = 'https://your-domain.com/api/v1'; // 프로덕션
  
  // WebSocket URL
  static const String wsUrl = 'ws://10.104.196.64:8005/api/v1'; // Android 에뮬레이터
  // static const String wsUrl = 'http://localhost:8000/api/v1'; // iOS 시뮬레이터
  // static const String wsUrl = 'https://your-domain.com/api/v1'; // 프로덕션

  // 비디오 URL 베이스
  static const String videoBaseUrl = 'http://10.104.196.64:8005/api/v1';

  // API 엔드포인트
  static const String kakaoLogin = '/auth/kakao/login';
  static const String refreshToken = '/auth/refresh';
  static const String userProfile = '/users/profile';
  
  // 스토리북 생성 관련
  static const String storybookGenerate = '/storybook/generate';
  static const String storybookStatus = '/storybook/generation';
}