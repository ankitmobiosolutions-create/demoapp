import '../entities/product.dart';

abstract interface class Products {
  Future<ProductPage> fetch(int skip);
}
