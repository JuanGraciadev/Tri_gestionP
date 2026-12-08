import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/user_entity.dart';

part 'user_model.g.dart';

@JsonSerializable()
class UserModel extends UserEntity {
  const UserModel({
    required super.idUsuario,
    required super.nombres,
    required super.email,
    required super.idRol,
    required super.estado,
    super.telefono,
    super.direccion,
    super.documentoNumero,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);

  Map<String, dynamic> toJson() => _$UserModelToJson(this);

  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      idUsuario: entity.idUsuario,
      nombres: entity.nombres,
      email: entity.email,
      idRol: entity.idRol,
      estado: entity.estado,
      telefono: entity.telefono,
      direccion: entity.direccion,
      documentoNumero: entity.documentoNumero,
    );
  }

  UserEntity toEntity() {
    return UserEntity(
      idUsuario: idUsuario,
      nombres: nombres,
      email: email,
      idRol: idRol,
      estado: estado,
      telefono: telefono,
      direccion: direccion,
      documentoNumero: documentoNumero,
    );
  }
}
