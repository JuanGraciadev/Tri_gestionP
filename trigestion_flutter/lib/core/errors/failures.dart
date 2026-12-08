import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  final int? statusCode;

  const Failure({
    required this.message,
    this.statusCode,
  });

  @override
  List<Object?> get props => [message, statusCode];
}

class ServerFailure extends Failure {
  const ServerFailure({
    required super.message,
    super.statusCode,
  });
}

class CacheFailure extends Failure {
  const CacheFailure({
    required super.message,
  }) : super(statusCode: null);
}

class NetworkFailure extends Failure {
  const NetworkFailure({
    required super.message,
  }) : super(statusCode: null);
}

class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
  }) : super(statusCode: null);
}

class AuthenticationFailure extends Failure {
  const AuthenticationFailure({
    required super.message,
    super.statusCode,
  });
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({
    super.message = 'No autorizado para realizar esta acción',
  }) : super(statusCode: 403);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure({
    super.message = 'Recurso no encontrado',
  }) : super(statusCode: 404);
}
