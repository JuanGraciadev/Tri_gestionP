import '../../../../core/utils/result.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class RegisterUseCase {
  final AuthRepository repository;

  RegisterUseCase({required this.repository});

  Future<Result<UserEntity>> call({
    required String nombres,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? direccion,
    String? documentoNumero,
    String? telefono,
  }) async {
    return await repository.register(
      nombres: nombres,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      direccion: direccion,
      documentoNumero: documentoNumero,
      telefono: telefono,
    );
  }
}
