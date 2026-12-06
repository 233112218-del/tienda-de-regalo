class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.price,
    required this.imageAsset,
    this.active = true,
    this.stock,
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final double price;
  final String imageAsset;
  final bool active;
  final int? stock;

  factory Product.fromFirestore(String id, Map<String, dynamic> data) {
    final name = data['name'];
    final category = data['category'];
    final description = data['description'];
    final price = data['price'];
    final image = data['imageUrl'] ?? data['imageAsset'];
    final active = data['active'];
    final rawStock = data['stock'];
    final int? stock;

    if (rawStock == null) {
      stock = null;
    } else if (rawStock is num &&
        rawStock >= 0 &&
        rawStock == rawStock.toInt()) {
      stock = rawStock.toInt();
    } else {
      throw FormatException('El stock del producto "$id" es inválido.');
    }

    if (name is! String ||
        category is! String ||
        description is! String ||
        price is! num ||
        (image != null && image is! String)) {
      throw FormatException('El producto "$id" tiene campos inválidos.');
    }

    return Product(
      id: id,
      name: name,
      category: category,
      description: description,
      price: price.toDouble(),
      imageAsset: image as String? ?? 'assets/images/regalo_azul.png',
      active: active is bool ? active : true,
      stock: stock,
    );
  }
}
