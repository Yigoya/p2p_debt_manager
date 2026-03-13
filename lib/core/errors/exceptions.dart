class AppException implements Exception {
  final String message;
  final int? code;

  const AppException({required this.message, this.code});

  @override
  String toString() => 'AppException: $message (code: $code)';
}

class DatabaseException extends AppException {
  const DatabaseException({required super.message, super.code});
}

class CryptoException extends AppException {
  const CryptoException({required super.message, super.code});
}

class NetworkException extends AppException {
  const NetworkException({required super.message, super.code});
}

class SyncException extends AppException {
  const SyncException({required super.message, super.code});
}

class ValidationException extends AppException {
  const ValidationException({required super.message, super.code});
}

class SignatureException extends AppException {
  const SignatureException({required super.message, super.code});
}
