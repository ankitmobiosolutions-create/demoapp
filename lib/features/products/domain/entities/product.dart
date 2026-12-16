class Product {
  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.image,
    required this.thumbnail,
    required this.price,
    required this.discount,
    required this.rating,
    required this.stock,
  });

  final int id, stock;
  final String title, description, category, image, thumbnail;
  final double price, discount, rating;
}

typedef ProductPage = ({List<Product> products, int total});
