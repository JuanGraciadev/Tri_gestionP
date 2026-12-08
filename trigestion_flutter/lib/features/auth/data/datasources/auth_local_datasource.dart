import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/user_model.dart';
import 'dart:convert';

abstract class AuthLocalDataSource {
  Future<void> saveAuthToken(String token);
  Future<String?> getAuthToken();
  Future<void> deleteAuthToken();
  Future<void> saveUserData(UserModel user);
  Future<UserModel?> getUserData();
  Future<void> clearUserData();
  Future<bool> isLoggedIn();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final FlutterSecureStorage secureStorage;
  final SharedPreferences sharedPreferences;

  AuthLocalDataSourceImpl({
    required this.secureStorage,
    required this.sharedPreferences,
  });

  @override
  Future<void> saveAuthToken(String token) async {
    try {
      await secureStorage.write(
        key: AppConstants.accessTokenKey,
        value: token,
      );
    } catch (e) {
      throw CacheException(message: 'Error al guardar token: $e');
    }
  }

  @override
  Future<String?> getAuthToken() async {
    try {
      return await secureStorage.read(key: AppConstants.accessTokenKey);
    } catch (e) {
      throw CacheException(message: 'Error al leer token: $e');
    }
  }

  @override
  Future<void> deleteAuthToken() async {
    try {
      await secureStorage.delete(key: AppConstants.accessTokenKey);
    } catch (e) {
      throw CacheException(message: 'Error al eliminar token: $e');
    }
  }

  @override
  Future<void> saveUserData(UserModel user) async {
    try {
      final userJson = jsonEncode(user.toJson());
      await sharedPreferences.setString('user_data', userJson);
      await sharedPreferences.setInt(AppConstants.userIdKey, user.idUsuario);
      await sharedPreferences.setInt(AppConstants.userRoleKey, user.idRol);
      await sharedPreferences.setString(AppConstants.userNameKey, user.nombres);
      await sharedPreferences.setString(AppConstants.userEmailKey, user.email);
    } catch (e) {
      throw CacheException(message: 'Error al guardar datos de usuario: $e');
    }
  }

  @override
  Future<UserModel?> getUserData() async {
    try {
      final userJson = sharedPreferences.getString('user_data');
      if (userJson == null) return null;
      
      final userMap = jsonDecode(userJson) as Map<String, dynamic>;
      return UserModel.fromJson(userMap);
    } catch (e) {
      throw CacheException(message: 'Error al leer datos de usuario: $e');
    }
  }

  @override
  Future<void> clearUserData() async {
    try {
      await secureStorage.deleteAll();
      await sharedPreferences.remove('user_data');
      await sharedPreferences.remove(AppConstants.userIdKey);
      await sharedPreferences.remove(AppConstants.userRoleKey);
      await sharedPreferences.remove(AppConstants.userNameKey);
      await sharedPreferences.remove(AppConstants.userEmailKey);
    } catch (e) {
      throw CacheException(message: 'Error al limpiar datos: $e');
    }
  }

  @override
  Future<bool> isLoggedIn() async {
    try {
      final token = await getAuthToken();
      return token != null && token.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
}
