import 'package:flutter_test/flutter_test.dart';
import 'package:tienda_regalos/features/cart/cart_provider.dart';
import 'package:tienda_regalos/features/favorites/favorites_provider.dart';
import 'package:tienda_regalos/models/product_model.dart';

const _limitado = Product(
  id: 'cartera-azul',
  name: 'Cartera Azul',
  category: 'Carteras',
  description: 'Prueba',
  price: 420,
  imageAsset: 'assets/images/cartera_azul.jpg',
  stock: 2,
);

const _agotado = Product(
  id: 'bolso-mini',
  name: 'Bolso Mini',
  category: 'Bolsos',
  description: 'Prueba',
  price: 550,
  imageAsset: 'assets/images/bolso_mini.webp',
  stock: 0,
);

const _sinLimite = Product(
  id: 'ramo-azul',
  name: 'Ramo Azul',
  category: 'Ramos',
  description: 'Prueba',
  price: 460,
  imageAsset: 'assets/images/ramo_azul.jpg',
);

void main() {
  group('Stock en el carrito', () {
    test('no deja agregar más unidades que las disponibles', () {
      final cart = CartProvider();

      expect(cart.addItem(_limitado, recipient: 'Ana', dedication: ''), isTrue);
      expect(cart.addItem(_limitado, recipient: 'Luis', dedication: ''), isTrue);
      // Ya hay 2 de 2, aunque estén en líneas distintas.
      expect(cart.addItem(_limitado, recipient: 'Eva', dedication: ''), isFalse);
      expect(cart.quantityOf(_limitado.id), 2);

      final firstLine = cart.items.first;
      expect(cart.increaseQuantity(firstLine), isFalse);
      expect(cart.itemCount, 2);
    });

    test('un producto agotado no se puede agregar', () {
      final cart = CartProvider();
      expect(cart.addItem(_agotado, recipient: 'Ana', dedication: ''), isFalse);
      expect(cart.items, isEmpty);
      expect(stockLimitMessage(_agotado), contains('agotado'));
    });

    test('sin stock registrado no hay límite', () {
      final cart = CartProvider();
      for (var i = 0; i < 10; i++) {
        expect(
          cart.addItem(_sinLimite, recipient: 'Ana', dedication: ''),
          isTrue,
        );
      }
      expect(cart.quantityOf(_sinLimite.id), 10);
    });

    test('al quitar una unidad se puede volver a agregar', () {
      final cart = CartProvider()
        ..addItem(_limitado, recipient: 'Ana', dedication: '')
        ..addItem(_limitado, recipient: 'Ana', dedication: '');
      expect(cart.canAddMore(_limitado), isFalse);

      cart.decreaseQuantity(cart.items.first);
      expect(cart.canAddMore(_limitado), isTrue);
    });
  });

  group('Favoritos', () {
    test('marcar y desmarcar un favorito', () async {
      final favorites = FavoritesProvider();

      await favorites.toggleFavorite(_sinLimite);
      expect(favorites.isFavorite(_sinLimite), isTrue);

      await favorites.toggleFavorite(_sinLimite);
      expect(favorites.isFavorite(_sinLimite), isFalse);
    });

    test('al cerrar sesión se vacían los favoritos', () async {
      final favorites = FavoritesProvider();
      await favorites.toggleFavorite(_sinLimite);

      favorites.clear();
      expect(favorites.favoriteProductIds, isEmpty);
    });
  });
}
