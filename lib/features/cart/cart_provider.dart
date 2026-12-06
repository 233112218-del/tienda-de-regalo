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

  void addItem(
    Product product, {
    required String recipient,
    required String dedication,
  }) {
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
  }

  void increaseQuantity(CartItem item) {
    final index = _items.indexOf(item);
    if (index == -1) return;
    _items[index] = item.copyWith(quantity: item.quantity + 1);
    notifyListeners();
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
