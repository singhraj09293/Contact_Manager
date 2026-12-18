sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No internet, timeout, or dropped connection. Safe to retry later.
class NetworkException extends AppException {
  const NetworkException([super.message = 'Network unavailable']);
}

/// The server says the record doesn't exist (404).
class NotFoundException extends AppException {
  const NotFoundException([super.message = 'Not found']);
}

/// Any other bad response from the server.
class ServerException extends AppException {
  const ServerException(this.statusCode, [super.message = 'Server error']);
  final int? statusCode;
}