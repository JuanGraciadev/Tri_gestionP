part of 'auth_bloc.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  const LoginRequested({
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [email, password];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}

class CheckAuthStatus extends AuthEvent {
  const CheckAuthStatus();
}

class RegisterRequested extends AuthEvent {
  final String nombres;
  final String email;
  final String password;
  final String passwordConfirmation;
  final String? direccion;
  final String? documentoNumero;
  final String? telefono;

  const RegisterRequested({
    required this.nombres,
    required this.email,
    required this.password,
    required this.passwordConfirmation,
    this.direccion,
    this.documentoNumero,
    this.telefono,
  });

  @override
  List<Object?> get props => [
        nombres,
        email,
        password,
        passwordConfirmation,
        direccion,
        documentoNumero,
        telefono,
      ];
}
