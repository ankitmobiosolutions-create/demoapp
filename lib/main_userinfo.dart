import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import 'features/userinfo/core/api.dart';
import 'features/userinfo/data/repositories/remote_users.dart';
import 'features/userinfo/data/repositories/secure_auth.dart';
import 'features/userinfo/domain/repositories/auth_repository.dart';
import 'features/userinfo/domain/repositories/user_repository.dart';
import 'features/userinfo/domain/usecases/user_usecases.dart';
import 'features/userinfo/userinfo_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final services = GetIt.asNewInstance();
  const storage = FlutterSecureStorage();
  final authDio = createUserDio();
  final auth = SecureAuthRepository(authDio, storage);
  final dio = createUserDio(readToken: auth.token);
  services.registerSingleton<AuthRepository>(auth);
  services.registerSingleton<Dio>(dio);
  services.registerLazySingleton<UserRepository>(() => RemoteUserRepository(dio));
  services.registerLazySingleton<LoadUsers>(() => LoadUsers(services<UserRepository>()));
  services.registerLazySingleton<LoadUserDetails>(
    () => LoadUserDetails(services<UserRepository>()),
  );
  runApp(UserInfoApp(services: services));
}
