import 'package:dio/dio.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client_simple.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<AuthResponseModel> login(String email, String password);
  Future<AuthResponseModel> register(Map<String, dynamic> userData);
  Future<void> logout();
  Future<UserModel> getCurrentUser();
  Future<UserModel> updateProfile(Map<String, dynamic> profileData);
  Future<void> updatePassword(String currentPassword, String newPassword);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClientSimple apiClient;

  AuthRemoteDataSourceImpl({required this.apiClient});

  String _extractErrorMessage(dynamic data, String fallback) {
    if (data is Map) {
      if (data['errors'] is Map) {
        final errors = data['errors'] as Map;
        if (errors.isNotEmpty) {
          final firstError = errors.values.first;
          if (firstError is List && firstError.isNotEmpty) {
            return firstError.first.toString();
          }
          return firstError.toString();
        }
      }
      if (data['message'] != null) {
        return data['message'].toString();
      }
    } else if (data is String && data.isNotEmpty) {
      if (!data.trimLeft().startsWith('<')) {
        return data;
      }
    }
    return fallback;
  }

  @override
  Future<AuthResponseModel> login(String email, String password) async {
    try {
      final response = await apiClient.login({
        'email': email,
        'password': password,
      });

      if (response.statusCode == 200 && response.data != null) {
        return AuthResponseModel.fromJson(response.data!);
      } else {
        throw ServerException(
          message: _extractErrorMessage(
            response.data,
            'Error al iniciar sesión',
          ),
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException(
          message: _extractErrorMessage(
            e.response?.data,
            'Credenciales incorrectas',
          ),
        );
      }
      throw ServerException(
        message: _extractErrorMessage(
          e.response?.data,
          e.response != null
              ? 'Error de servidor (${e.response?.statusCode})'
              : 'Error de conexión (${e.type.name}): ${e.message ?? 'sin respuesta'}',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<AuthResponseModel> register(Map<String, dynamic> userData) async {
    try {
      final response = await apiClient.register(userData);

      if ((response.statusCode == 201 || response.statusCode == 200) &&
          response.data != null) {
        return AuthResponseModel.fromJson(response.data!);
      } else {
        throw ServerException(
          message: _extractErrorMessage(
            response.data,
            'Error al registrar usuario',
          ),
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      throw ServerException(
        message: _extractErrorMessage(
          e.response?.data,
          e.response != null
              ? 'Error de servidor (${e.response?.statusCode})'
              : 'Error de conexión (${e.type.name}): ${e.message ?? 'sin respuesta'}',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<void> logout() async {
    try {
      await apiClient.logout();
    } on DioException catch (e) {
      throw ServerException(
        message: _extractErrorMessage(
          e.response?.data,
          'Error al cerrar sesión',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<UserModel> getCurrentUser() async {
    try {
      final response = await apiClient.getCurrentUser();

      if (response.statusCode == 200 && response.data != null) {
        return UserModel.fromJson(response.data!['user']);
      } else {
        throw ServerException(
          message: _extractErrorMessage(
            response.data,
            'Error al obtener usuario',
          ),
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw UnauthorizedException();
      }
      throw ServerException(
        message: _extractErrorMessage(
          e.response?.data,
          e.response != null
              ? 'Error de servidor (${e.response?.statusCode})'
              : 'Error de conexión (${e.type.name}): ${e.message ?? 'sin respuesta'}',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<UserModel> updateProfile(Map<String, dynamic> profileData) async {
    try {
      final response = await apiClient.updateProfile(profileData);

      if (response.statusCode == 200 && response.data != null) {
        return UserModel.fromJson(response.data!['user']);
      } else {
        throw ServerException(
          message: _extractErrorMessage(
            response.data,
            'Error al actualizar perfil',
          ),
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      throw ServerException(
        message: _extractErrorMessage(
          e.response?.data,
          e.response != null
              ? 'Error de servidor (${e.response?.statusCode})'
              : 'Error de conexión (${e.type.name}): ${e.message ?? 'sin respuesta'}',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<void> updatePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      final response = await apiClient.updatePassword({
        'current_password': currentPassword,
        'password': newPassword,
        'password_confirmation': newPassword,
      });

      if (response.statusCode != 200) {
        throw ServerException(
          message: _extractErrorMessage(
            response.data,
            'Error al cambiar contraseña',
          ),
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      throw ServerException(
        message: _extractErrorMessage(
          e.response?.data,
          e.response != null
              ? 'Error de servidor (${e.response?.statusCode})'
              : 'Error de conexión (${e.type.name}): ${e.message ?? 'sin respuesta'}',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }
}
