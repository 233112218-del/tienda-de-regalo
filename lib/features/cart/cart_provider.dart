import 'package:flutter/material.dart';

import '../../models/product_model.dart';

class CartItem {
  const CartItem({
    required this.product,
    required this.recipient,
    required this.dedication,
    this.quantity = 1,
  });

  final Product product;
  final String recipient;
  final String dedication;
  final int quantity;

  CartItem copyWith({int? quantity}) => CartItem(
    product: product,
    recipient: recipient,
    dedication: dedication,
    quantity: quantity ?? this.quantity,
  );
}

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);

  int get itemCount =>
      _items.fold(0, (total, current) => total + current.quantity);

  double get totalPrice => _items.fold(
    0,
    (total, current) => total + current.product.price * current.quantity,
  );

  /// Unidades de un producto que ya están en el carrito, sumando todas
  /// las líneas (el mismo producto puede ir con distintas dedicatorias).
  int quantityOf(String productId) => _items
      .where((item) => item.product.id == productId)
      .fold(0, (total, item) => total + item.quantity);

  /// Indica si se puede agregar una unidad más del producto sin pasar
  /// las existencias. `stock == null` significa que no hay límite.
  bool canAddMore(Product product) {
    final stock = product.stock;
    if (stock == null) return true;
    return quantityOf(product.id) < stock;
  }

  /// Agrega una unidad. Devuelve `false` si ya no hay existencias
  /// suficientes y no se agregó nada.
  bool addItem(
    Product product, {
    required String recipient,
    required String dedication,
  }) {
    if (!canAddMore(product)) return false;

    final index = _items.indexWhere(
      (item) =>
          item.product.id == product.id &&
          item.recipient == recipient &&
          item.dedication == dedication,
    );
    if (index == -1) {
      _items.add(
        CartItem(
          product: product,
          recipient: recipient,
          dedication: dedication,
        ),
      );
    } else {
      _items[index] = _items[index].copyWith(
        quantity: _items[index].quantity + 1,
      );
    }
    notifyListeners();
    return true;
  }

  /// Suma una unidad a la línea. Devuelve `false` si se llegó al límite
  /// de existencias.
  bool increaseQuantity(CartItem item) {
    final index = _items.indexOf(item);
    if (index == -1) return false;
    if (!canAddMore(item.product)) return false;
    _items[index] = item.copyWith(quantity: item.quantity + 1);
    notifyListeners();
    return true;
  }

  void decreaseQuantity(CartItem item) {
    final index = _items.indexOf(item);
    if (index == -1) return;
    if (item.quantity <= 1) {
      _items.removeAt(index);
    } else {
      _items[index] = item.copyWith(quantity: item.quantity - 1);
    }
    notifyListeners();
  }

  void removeItem(CartItem item) {
    _items.remove(item);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}

/// Mensaje estándar cuando se intenta pasar las existencias.
String stockLimitMessage(Product product) {
  final stock = product.stock ?? 0;
  if (stock == 0) return '"${product.name}" está agotado.';
  return stock == 1
      ? 'Solo hay 1 unidad disponible de "${product.name}".'
      : 'Solo hay $stock unidades disponibles de "${product.name}".';
}
