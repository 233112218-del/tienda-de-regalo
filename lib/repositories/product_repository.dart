import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product_model.dart';

class ProductRepository {
  ProductRepository({this.firestore, this.useLocalCatalog = false});

  final FirebaseFirestore? firestore;
  final bool useLocalCatalog;

  CollectionReference<Map<String, dynamic>> get _products =>
      (firestore ?? FirebaseFirestore.instance).collection('products');

  static const _giftImage = 'assets/images/regalo_azul.png';

  Stream<List<Product>> watchProducts() {
    if (useLocalCatalog) return Stream.value(getProducts());

    return _products.snapshots().map((snapshot) {
      return snapshot.docs
          .where((document) => document.data()['active'] != false)
          .map(
            (document) => _withLocalImage(
              Product.fromFirestore(document.id, document.data()),
            ),
          )
          .toList();
    });
  }

  Stream<List<Product>> watchAllProducts() {
    if (useLocalCatalog) return Stream.value(getProducts());

    return _products.snapshots().map((snapshot) {
      return snapshot.docs
          .map(
            (document) => _withLocalImage(
              Product.fromFirestore(document.id, document.data()),
            ),
          )
          .toList();
    });
  }

  /// Si el producto de Firestore no tiene imagen propia (no tiene
  /// `imageUrl` o usa la imagen genérica), toma la imagen del catálogo
  /// local buscándolo por id o por nombre.
  Product _withLocalImage(Product product) {
    final current = product.imageAsset.trim();
    if (current.isNotEmpty && current != _giftImage) return product;

    final name = _normalize(product.name);
    for (final local in getProducts()) {
      final matches = local.id == product.id || _normalize(local.name) == name;
      if (!matches) continue;
      if (local.imageAsset == _giftImage) return product;
      return Product(
        id: product.id,
        name: product.name,
        category: product.category,
        description: product.description,
        price: product.price,
        imageAsset: local.imageAsset,
        active: product.active,
        stock: product.stock,
      );
    }
    return product;
  }

  static String _normalize(String value) {
    const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u'};
    var result = value.trim().toLowerCase();
    accents.forEach((from, to) => result = result.replaceAll(from, to));
    return result;
  }

  Future<void> saveProduct(Product product) async {
    if (useLocalCatalog) return;

    final payload = <String, dynamic>{
      'name': product.name.trim(),
      'category': product.category.trim(),
      'description': product.description.trim(),
      'price': product.price,
      'imageUrl': product.imageAsset.trim().isEmpty
          ? _giftImage
          : product.imageAsset.trim(),
      'active': product.active,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (product.stock != null) {
      payload['stock'] = product.stock;
    } else if (product.id.trim().isNotEmpty) {
      payload['stock'] = FieldValue.delete();
    }

    if (product.id.trim().isEmpty) {
      await _products.add({
        ...payload,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await _products.doc(product.id).set(payload, SetOptions(merge: true));
    }
  }

  Future<void> setProductActive(String productId, bool active) async {
    if (useLocalCatalog) return;
    await _products.doc(productId).update({
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteProduct(String productId) async {
    if (useLocalCatalog) return;
    await _products.doc(productId).delete();
  }

  List<Product> getProducts() => const [
    Product(
      id: 'ramo-primavera',
      name: 'Ramo Primavera',
      category: 'Ramos',
      description:
          'Un ramo lleno de color para celebrar esos momentos que merecen '
          'quedarse en la memoria.',
      price: 520,
      imageAsset: 'assets/images/ramo_primavera.jpg',
    ),
    Product(
      id: 'ramo-azul',
      name: 'Ramo Azul',
      category: 'Ramos',
      description:
          'Flores seleccionadas y envueltas con cariño en tonos azules.',
      price: 460,
      imageAsset: 'assets/images/ramo_azul.jpg',
    ),
    Product(
      id: 'cartera-clasica',
      name: 'Cartera Clásica',
      category: 'Carteras',
      description: 'Una cartera práctica y elegante, el detalle ideal para todos los días.',
      price: 380,
      imageAsset: 'assets/images/cartera_clasica.jpg',
    ),
    Product(
      id: 'cartera-azul',
      name: 'Cartera Azul',
      category: 'Carteras',
      description:
          'Diseño atemporal en azul marino para llevar todo lo importante.',
      price: 420,
      imageAsset: 'assets/images/cartera_azul.jpg',
    ),
    Product(
      id: 'bolso-urbano',
      name: 'Bolso Urbano',
      category: 'Bolsos',
      description:
          'Un bolso versátil con espacio para acompañarte en cada aventura.',
      price: 690,
      imageAsset: 'assets/images/bolso_urbano.jpg',
    ),
    Product(
      id: 'bolso-mini',
      name: 'Bolso Mini',
      category: 'Bolsos',
      description:
          'Un accesorio ligero y encantador para ocasiones especiales.',
      price: 550,
      imageAsset: 'assets/images/bolso_mini.jpg',
    ),
    Product(
      id: 'bufanda-suave',
      name: 'Bufanda Suave',
      category: 'Ropa',
      description: 'Suave al tacto y perfecta para regalar un abrazo en los días frescos.',
      price: 340,
      imageAsset: 'assets/images/bufanda_suave.jpg',
    ),
    Product(
      id: 'sueter-comodo',
      name: 'Suéter Cómodo',
      category: 'Ropa',
      description: 'Una prenda cómoda y cálida para disfrutar cada temporada.',
      price: 780,
      imageAsset: 'assets/images/sueter_comodo.jpg',
    ),
    Product(
      id: 'bufanda-larga',
      name: 'Bufanda Larga',
      category: 'Ropa',
      description:
          'Una bufanda elegante y larga que añade estilo a cualquier atuendo.',
      price: 410,
      imageAsset: 'assets/images/bufanda_larga.jpg',
    ),
    Product(
      id: 'ramo-lilis-blancas',
      name: 'Ramo de Lilis Blancas',
      category: 'Ramos',
      description:
          'Elegante ramo de lilis blancas acompañadas de nube y follaje verde, envuelto en papel color vino con listón de satín. Ideal para expresar cariño, admiración o felicitar en una ocasión especial.',
      price: 650,
      imageAsset: 'assets/images/ramo-6liliums.jpg',
    ),
  ];
}
