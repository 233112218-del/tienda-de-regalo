import 'package:flutter_test/flutter_test.dart';
import 'package:tienda_regalos/features/cart/cart_provider.dart';
import 'package:tienda_regalos/repositories/product_repository.dart';

void main() {
  test('agrupa productos iguales y actualiza cantidades, contador y total', () {
    final provider = CartProvider();
    final product = ProductRepository(useLocalCatalog: true)
        .getProducts()
        .first;

    provider.addItem(product, recipient: 'Alex', dedication: 'Felicidades');
    provider.addItem(product, recipient: 'Alex', dedication: 'Felicidades');

    expect(provider.items, hasLength(1));
    expect(provider.items.single.quantity, 2);
    expect(provider.itemCount, 2);
    expect(provider.totalPrice, product.price * 2);

    provider.decreaseQuantity(provider.items.single);

    expect(provider.items.single.quantity, 1);
    expect(provider.itemCount, 1);
    expect(provider.totalPrice, product.price);

    provider.decreaseQuantity(provider.items.single);

    expect(provider.items, isEmpty);
    expect(provider.itemCount, 0);
    expect(provider.totalPrice, 0);
  });

  test('mantiene líneas separadas para destinatarios distintos', () {
    final provider = CartProvider();
    final product = ProductRepository(useLocalCatalog: true)
        .getProducts()
        .first;

    provider.addItem(product, recipient: 'Alex', dedication: '');
    provider.addItem(product, recipient: 'Sam', dedication: '');

    expect(provider.items, hasLength(2));
    expect(provider.itemCount, 2);
  });
}
