class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://i2q57v4q.ap-southeast.insforge.app';
  static const String anonKey =
      'anon_b48dd37f5c7775f95858917b2e0e231e44f3befd8f67feb48e57073f578b75f7';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // InsForge Auth Endpoints
  static const String login = '/api/auth/sessions';
  static const String register = '/api/auth/users';
  static const String logout = '/api/auth/logout';
  static const String currentSession = '/api/auth/sessions/current';
  static const String verifyEmail = '/api/auth/email/verify';
  static const String sendVerification = '/api/auth/email/send-verification';
  static const String googleOAuth = '/api/auth/oauth/google';
  static const String oauthExchange = '/api/auth/oauth/exchange';

  // App Endpoints
  static const String items = '/api/database/records/items';
  static const String upload = '/api/storage/buckets';
  static const String userProfile = '/api/auth/profiles/current';
}
