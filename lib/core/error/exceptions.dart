class AppException implements Exception {
  final String message;
  final int? statusCode;

  const AppException(this.message, [this.statusCode]);

  @override
  String toString() => 'AppException: $message (code: $statusCode)';
}

class ServerException extends AppException {
  const ServerException([super.message = 'Internal server error', super.statusCode]);
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'No internet connection']);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([super.message = 'Session expired, please login again']);
}

class NotFoundException extends AppException {
  const NotFoundException([super.message = 'Resource not found']);
}
