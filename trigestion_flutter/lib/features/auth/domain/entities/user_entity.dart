import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final int idUsuario;
  final String nombres;
  final String email;
  final int idRol;
  final int estado;
  final String? telefono;
  final String? direccion;
  final String? documentoNumero;

  const UserEntity({
    required this.idUsuario,
    required this.nombres,
    required this.email,
    required this.idRol,
    required this.estado,
    this.telefono,
    this.direccion,
    this.documentoNumero,
  });

  bool get isActive => estado == 1;
  bool get isAdmin => idRol == 1;
  bool get isTrabajador => idRol == 2;
  bool get isCliente => idRol == 3;
  
  String get roleName {
    switch (idRol) {
      case 1:
        return 'Administrador';
      case 2:
        return 'Trabajador';
      case 3:
        return 'Cliente';
      default:
        return 'Desconocido';
    }
  }

  @override
  List<Object?> get props => [
        idUsuario,
        nombres,
        email,
        idRol,
        estado,
        telefono,
        direccion,
        documentoNumero,
      ];
}
