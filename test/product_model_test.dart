import 'package:flutter_test/flutter_test.dart';
import 'package:tienda_regalos/models/product_model.dart';

void main() {
  test('lee productos de Firestore con precio numérico y URL de imagen', () {
    final product = Product.fromFirestore('ramo-azul', {
      'name': 'Ramo Azul',
      'category': 'Ramos',
      'description': 'Flores azules',
      'price': 460,
      'imageUrl': 'https://example.com/ramo.jpg',
      'active': true,
    });

    expect(product.id, 'ramo-azul');
    expect(product.price, 460.0);
    expect(product.imageAsset, 'https://example.com/ramo.jpg');
    expect(product.stock, isNull);
  });

  test('lee el stock y rechaza cantidades inválidas', () {
    final product = Product.fromFirestore('ramo-azul', {
      'name': 'Ramo Azul',
      'category': 'Ramos',
      'description': 'Flores azules',
      'price': 460,
      'stock': 8,
    });

    expect(product.stock, 8);
    expect(
      () => Product.fromFirestore('ramo-azul', {
        'name': 'Ramo Azul',
        'category': 'Ramos',
        'description': 'Flores azules',
        'price': 460,
        'stock': -1,
      }),
      throwsFormatException,
    );
  });

  test('rechaza documentos con campos obligatorios inválidos', () {
    expect(
      () => Product.fromFirestore('incompleto', {
        'name': 'Producto',
        'price': 'sin precio',
      }),
      throwsFormatException,
    );
  });
}
