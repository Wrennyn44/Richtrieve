class AppException implements Exception {
  final String message;
  final int? statusCode;

  const AppException(this.message, [this.statusCode]);

  @override
  String toString() => 'AppException: $message (code: $statusCode)';
}

class ServerException extends AppException {
  const ServerException([
    super.message = 'Internal server error',
    super.statusCode,
  ]);
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'No internet connection']);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Session expired, please login again',
  ]);
}

class NotFoundException extends AppException {
  const NotFoundException([super.message = 'Resource not found']);
}

String backendReadErrorMessage(Object error) {
  if (error is AppException) return error.message;
  final message = error.toString();
  if (message.toLowerCase().contains('socketexception') ||
      message.toLowerCase().contains('failed host lookup')) {
    return "You're offline. Check your internet connection and try again.";
  }
  return 'Could not load data. Check your connection and Supabase configuration.';
}
