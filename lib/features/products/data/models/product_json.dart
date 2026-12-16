import '../../domain/entities/product.dart';

Product parseProduct(Map<String, dynamic> json) {
  final thumbnail = json['thumbnail'] as String;
  final images = json['images'] as List?;
  return Product(
    id: json['id'] as int,
    title: json['title'] as String,
    description: json['description'] as String,
    category: json['category'] as String,
    thumbnail: thumbnail,
    image: images == null || images.isEmpty ? thumbnail : images.first as String,
    stock: json['stock'] as int,
    price: (json['price'] as num).toDouble(),
    discount: (json['discountPercentage'] as num).toDouble(),
    rating: (json['rating'] as num).toDouble(),
  );
}
