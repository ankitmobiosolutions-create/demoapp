import 'package:dio/dio.dart';

import '../../../../core/errors/catalog_failure.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/products.dart';
import '../datasources/product_api.dart';
import '../models/product_json.dart';

class ApiProducts implements Products {
  const ApiProducts(this.api);
  final ProductApi api;

  @override
  Future<ProductPage> fetch(int skip) async {
    try {
      final data = await api.page(skip);
      return (
        products: (data['products'] as List)
            .cast<Map<String, dynamic>>()
            .map(parseProduct)
            .toList(),
        total: data['total'] as int,
      );
    } on DioException catch (error) {
      throw CatalogFailure(switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout => 'The request timed out.',
        DioExceptionType.badResponse => 'The store is unavailable.',
        _ => 'Could not connect. Check your internet connection.',
      });
    } on FormatException {
      throw const CatalogFailure('Invalid product data.');
    } on TypeError {
      throw const CatalogFailure('Incomplete product data.');
    }
  }
}
