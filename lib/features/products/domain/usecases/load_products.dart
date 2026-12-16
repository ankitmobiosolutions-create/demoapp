import '../repositories/products.dart';
import '../entities/product.dart';

class LoadProducts {
  const LoadProducts(this.repository);
  final Products repository;

  Future<ProductPage> call(int skip) => repository.fetch(skip);
}
