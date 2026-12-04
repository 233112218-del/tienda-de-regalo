import 'package:cloud_firestore/cloud_firestore.dart';

import '../features/cart/cart_provider.dart';

abstract interface class OrderRepository {
  Future<String> createOrder(List<CartItem> items);
}

class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository({FirebaseFirestore? firestore})
    : _orders = (firestore ?? FirebaseFirestore.instance).collection('orders');

  final CollectionReference<Map<String, dynamic>> _orders;

  @override
  Future<String> createOrder(List<CartItem> items) async {
    if (items.isEmpty) {
      throw ArgumentError.value(
        items,
        'items',
        'El pedido no puede estar vacío.',
      );
    }

    final total = items.fold<double>(
      0,
      (amount, item) => amount + item.product.price,
    );
    final document = await _orders.add({
      'items': items
          .map(
            (item) => {
              'productId': item.product.id,
              'name': item.product.name,
              'category': item.product.category,
              'price': item.product.price,
              'recipient': item.recipient,
              'dedication': item.dedication,
            },
          )
          .toList(),
      'total': total,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }
}
