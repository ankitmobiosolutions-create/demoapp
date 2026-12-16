import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/api.dart';
import '../../domain/repositories/auth_repository.dart';

class SecureAuthRepository implements AuthRepository {
  SecureAuthRepository(this.dio, this.storage);
  final Dio dio;
  final FlutterSecureStorage storage;
  static const tokenKey = 'userinfo_access_token';

  @override
  Future<String?> token() => storage.read(key: tokenKey);

  @override
  Future<bool> hasSession() async {
    final currentToken = await token();
    if (currentToken == null || currentToken.isEmpty) return false;
    try {
      await dio.get<Map<String, dynamic>>(
        UserApiEndpoints.me,
        options: Options(headers: {'Authorization': 'Bearer $currentToken'}),
      );
      return true;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await storage.delete(key: tokenKey);
      }
      return false;
    }
  }

  @override
  Future<void> login({required String username, required String password}) async {
    final response = await dio.post<Map<String, dynamic>>(
      UserApiEndpoints.login,
      data: {'username': username, 'password': password, 'expiresInMins': 60},
    );
    final tokenValue = response.data?['accessToken'];
    if (tokenValue is! String || tokenValue.isEmpty) {
      throw StateError('Login response did not contain an access token.');
    }
    await storage.write(key: tokenKey, value: tokenValue);
  }

  @override
  Future<void> logout() => storage.delete(key: tokenKey);
}
