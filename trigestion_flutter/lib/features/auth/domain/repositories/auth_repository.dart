import '../../../../core/utils/result.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Result<UserEntity>> login(String email, String password);
  Future<Result<UserEntity>> register({
    required String nombres,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? direccion,
    String? documentoNumero,
    String? telefono,
  });
  Future<Result<void>> logout();
  Future<Result<UserEntity>> getCurrentUser();
  Future<Result<UserEntity>> updateProfile(Map<String, dynamic> profileData);
  Future<Result<void>> updatePassword(String currentPassword, String newPassword);
  Future<bool> isLoggedIn();
  Future<UserEntity?> getCachedUser();
}
