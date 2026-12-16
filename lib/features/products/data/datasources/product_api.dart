import 'package:dio/dio.dart';

import '../../../../core/constants/catalog.dart';

class ProductApi {
  const ProductApi(this.client);
  final Dio client;

  Future<Map<String, dynamic>> page(int skip) async {
    final response = await client.get<Map<String, dynamic>>(
      productsPath,
      queryParameters: {'limit': pageSize, 'skip': skip},
    );
    return response.data ?? (throw const FormatException());
  }
}
