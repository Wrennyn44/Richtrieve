class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://api.example.com/v1';
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // Endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String items = '/items';
  static const String upload = '/upload';
  static const String userProfile = '/users/me';
}
