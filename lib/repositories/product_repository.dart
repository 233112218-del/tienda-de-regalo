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
            (document) => Product.fromFirestore(document.id, document.data()),
          )
          .toList();
    });
  }

  Stream<List<Product>> watchAllProducts() {
    if (useLocalCatalog) return Stream.value(getProducts());

    return _products.snapshots().map((snapshot) {
      return snapshot.docs
          .map(
            (document) => Product.fromFirestore(document.id, document.data()),
          )
          .toList();
    });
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
      imageAsset: _giftImage,
    ),
    Product(
      id: 'ramo-azul',
      name: 'Ramo Azul',
      category: 'Ramos',
      description:
          'Flores seleccionadas y envueltas con cariño en tonos azules.',
      price: 460,
      imageAsset: _giftImage,
    ),
    Product(
      id: 'cartera-clasica',
      name: 'Cartera Clásica',
      category: 'Carteras',
      description: 'Una cartera práctica y elegante, el detalle ideal para todos los días.',
      price: 380,
      imageAsset: _giftImage,
    ),
    Product(
      id: 'cartera-azul',
      name: 'Cartera Azul',
      category: 'Carteras',
      description:
          'Diseño atemporal en azul marino para llevar todo lo importante.',
      price: 420,
      imageAsset: _giftImage,
    ),
    Product(
      id: 'bolso-urbano',
      name: 'Bolso Urbano',
      category: 'Bolsos',
      description:
          'Un bolso versátil con espacio para acompañarte en cada aventura.',
      price: 690,
      imageAsset: _giftImage,
    ),
    Product(
      id: 'bolso-mini',
      name: 'Bolso Mini',
      category: 'Bolsos',
      description:
          'Un accesorio ligero y encantador para ocasiones especiales.',
      price: 550,
      imageAsset: _giftImage,
    ),
    Product(
      id: 'bufanda-suave',
      name: 'Bufanda Suave',
      category: 'Ropa',
      description: 'Suave al tacto y perfecta para regalar un abrazo en los días frescos.',
      price: 340,
      imageAsset: _giftImage,
    ),
    Product(
      id: 'sueter-comodo',
      name: 'Suéter Cómodo',
      category: 'Ropa',
      description: 'Una prenda cómoda y cálida para disfrutar cada temporada.',
      price: 780,
      imageAsset: _giftImage,
    ),
    Product(
      id: 'bufanda-larga',
      name: 'Bufanda Larga',
      category: 'Ropa',
      description:
          'Una bufanda elegante y larga que añade estilo a cualquier atuendo.',
      price: 410,
      imageAsset: 'assets/images/bufanda-larga.png',
    ),
  ];
}
