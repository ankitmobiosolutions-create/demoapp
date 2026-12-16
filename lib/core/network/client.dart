import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/catalog.dart';

Dio createClient() {
  final client = Dio(BaseOptions(
    baseUrl: apiOrigin,
    connectTimeout: timeout,
    receiveTimeout: timeout,
  ));
  if (kDebugMode) {
    client.interceptors.add(LogInterceptor());
  }
  return client;
}
