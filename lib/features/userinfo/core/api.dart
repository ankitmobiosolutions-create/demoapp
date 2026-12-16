import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class UserApiEndpoints {
  static const login = '/auth/login';
  static const me = '/auth/me';
  static const users = '/users';
  static String user(int id) => '/users/$id';
}

Dio createUserDio({Future<String?> Function()? readToken}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://dummyjson.com',
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      sendTimeout: const Duration(seconds: 12),
    ),
  );
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      if (readToken != null &&
          options.path != UserApiEndpoints.login) {
        final token = await readToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
      }
      if (kDebugMode) {
        debugPrint('[User API] ${options.method} ${options.path}');
      }
      handler.next(options);
    },
    onError: (error, handler) {
      if (kDebugMode) {
        debugPrint('[User API] ${error.type} ${error.requestOptions.path}');
      }
      handler.next(error);
    },
  ));
  return dio;
}

String readableApiError(Object error) {
  if (error is DioException) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'The request timed out. Please retry.';
    }
    if (error.response?.statusCode == 401) {
      return 'Invalid credentials or expired session.';
    }
    if (error.type == DioExceptionType.connectionError) {
      return 'Unable to connect. Check your internet connection.';
    }
    return 'Request failed. Please try again.';
  }
  return 'Something went wrong. Please try again.';
}
