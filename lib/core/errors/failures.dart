import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  final int? code;

  const Failure({required this.message, this.code});

  @override
  List<Object?> get props => [message, code];
}

class DatabaseFailure extends Failure {
  const DatabaseFailure({required super.message, super.code});
}

class CryptoFailure extends Failure {
  const CryptoFailure({required super.message, super.code});
}

class NetworkFailure extends Failure {
  const NetworkFailure({required super.message, super.code});
}

class SyncFailure extends Failure {
  const SyncFailure({required super.message, super.code});
}

class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, super.code});
}

class SignatureFailure extends Failure {
  const SignatureFailure({required super.message, super.code});
}

class TransactionFailure extends Failure {
  const TransactionFailure({required super.message, super.code});
}
