import 'package:cloud_firestore/cloud_firestore.dart';

import '../features/cart/cart_provider.dart';
import '../models/order_model.dart';

abstract interface class OrderRepository {
  Future<String> createOrder(
    List<CartItem> items, {
    String? userId,
    String? userEmail,
    String? userName,
  });

  Stream<List<OrderRecord>> watchUserOrders(String userId);

  Stream<List<OrderRecord>> watchAllOrders();

  Future<void> updateOrderStatus(String orderId, String status);
}

class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository({FirebaseFirestore? firestore})
    : _orders = (firestore ?? FirebaseFirestore.instance).collection('orders');

  final CollectionReference<Map<String, dynamic>> _orders;

  @override
  Future<String> createOrder(
    List<CartItem> items, {
    String? userId,
    String? userEmail,
    String? userName,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError.value(
        items,
        'items',
        'El pedido no puede estar vacío.',
      );
    }

    final total = items.fold<double>(
      0,
      (amount, item) => amount + item.product.price * item.quantity,
    );
    final payload = <String, dynamic>{
      'items': items
          .map(
            (item) => {
              'productId': item.product.id,
              'name': item.product.name,
              'category': item.product.category,
              'price': item.product.price,
              'quantity': item.quantity,
              'recipient': item.recipient,
              'dedication': item.dedication,
            },
          )
          .toList(),
      'total': total,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'userId': ?userId,
      'userEmail': ?userEmail,
      'userName': ?userName,
    };

    final document = await _orders.add(payload);
    return document.id;
  }

  @override
  Stream<List<OrderRecord>> watchUserOrders(String userId) {
    return _orders.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      final orders = snapshot.docs
          .map((doc) => OrderRecord.fromFirestore(doc.id, doc.data()))
          .toList();
      orders.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      return orders;
    });
  }

  @override
  Stream<List<OrderRecord>> watchAllOrders() {
    return _orders.orderBy('createdAt', descending: true).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs
          .map((doc) => OrderRecord.fromFirestore(doc.id, doc.data()))
          .toList();
    });
  }

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {
    await _orders.doc(orderId).update({'status': status});
  }
}
