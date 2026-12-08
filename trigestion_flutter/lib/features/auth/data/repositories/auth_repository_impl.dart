import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Result<UserEntity>> login(String email, String password) async {
    try {
      final authResponse = await remoteDataSource.login(email, password);
      
      // Guardar token y datos de usuario localmente
      await localDataSource.saveAuthToken(authResponse.token);
      await localDataSource.saveUserData(authResponse.user);
      
      return Result.success(authResponse.user.toEntity());
    } on UnauthorizedException catch (e) {
      return Result.error(AuthenticationFailure(message: e.message));
    } on ServerException catch (e) {
      return Result.error(
        ServerFailure(message: e.message, statusCode: e.statusCode),
      );
    } on NetworkException catch (e) {
      return Result.error(NetworkFailure(message: e.message));
    } catch (e) {
      return Result.error(
        ServerFailure(message: 'Error inesperado: $e'),
      );
    }
  }

  @override
  Future<Result<UserEntity>> register({
    required String nombres,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? direccion,
    String? documentoNumero,
    String? telefono,
  }) async {
    try {
      final userData = {
        'nombres': nombres,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
        if (direccion != null && direccion.isNotEmpty) 'direccion': direccion,
        if (documentoNumero != null && documentoNumero.isNotEmpty)
          'documento_numero': documentoNumero,
        if (telefono != null && telefono.isNotEmpty) 'telefono': telefono,
      };

      final authResponse = await remoteDataSource.register(userData);
      
      // No iniciar sesión automáticamente tras el registro
      return Result.success(authResponse.user.toEntity());
    } on ServerException catch (e) {
      return Result.error(
        ServerFailure(message: e.message, statusCode: e.statusCode),
      );
    } on NetworkException catch (e) {
      return Result.error(NetworkFailure(message: e.message));
    } catch (e) {
      return Result.error(
        ServerFailure(message: 'Error inesperado: $e'),
      );
    }
  }

  @override
  Future<Result<void>> logout() async {
    await localDataSource.clearUserData();
    try {
      await remoteDataSource.logout();
    } catch (_) {
      // Ignorar errores de red al cerrar sesión; los datos locales ya se limpiaron
    }
    return Result.success(null);
  }

  @override
  Future<Result<UserEntity>> getCurrentUser() async {
    try {
      final hasToken = await localDataSource.isLoggedIn();
      if (!hasToken) {
        return Result.error(
          const AuthenticationFailure(message: 'No hay sesión activa'),
        );
      }

      // Actualizar desde el servidor
      final user = await remoteDataSource.getCurrentUser();
      await localDataSource.saveUserData(user);
      
      return Result.success(user.toEntity());
    } on UnauthorizedException catch (e) {
      await localDataSource.clearUserData();
      return Result.error(AuthenticationFailure(message: e.message));
    } on ServerException catch (e) {
      // Si falla el servidor, devolver el caché si existe
      final cachedUser = await localDataSource.getUserData();
      if (cachedUser != null) {
        return Result.success(cachedUser.toEntity());
      }
      return Result.error(
        ServerFailure(message: e.message, statusCode: e.statusCode),
      );
    } catch (e) {
      return Result.error(
        ServerFailure(message: 'Error inesperado: $e'),
      );
    }
  }

  @override
  Future<Result<UserEntity>> updateProfile(
    Map<String, dynamic> profileData,
  ) async {
    try {
      final user = await remoteDataSource.updateProfile(profileData);
      await localDataSource.saveUserData(user);
      return Result.success(user.toEntity());
    } on ServerException catch (e) {
      return Result.error(
        ServerFailure(message: e.message, statusCode: e.statusCode),
      );
    } catch (e) {
      return Result.error(
        ServerFailure(message: 'Error inesperado: $e'),
      );
    }
  }

  @override
  Future<Result<void>> updatePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      await remoteDataSource.updatePassword(currentPassword, newPassword);
      return Result.success(null);
    } on ServerException catch (e) {
      return Result.error(
        ServerFailure(message: e.message, statusCode: e.statusCode),
      );
    } catch (e) {
      return Result.error(
        ServerFailure(message: 'Error inesperado: $e'),
      );
    }
  }

  @override
  Future<bool> isLoggedIn() async {
    return await localDataSource.isLoggedIn();
  }

  @override
  Future<UserEntity?> getCachedUser() async {
    final user = await localDataSource.getUserData();
    return user?.toEntity();
  }
}
