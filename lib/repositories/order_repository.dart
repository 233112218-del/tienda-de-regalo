import 'package:cloud_firestore/cloud_firestore.dart';

import '../features/cart/cart_provider.dart';
import '../models/order_model.dart';

/// Se lanza cuando, al confirmar el pedido, ya no hay existencias
/// suficientes de algún producto.
class OutOfStockException implements Exception {
  const OutOfStockException({
    required this.productName,
    required this.available,
  });

  final String productName;
  final int available;

  String get message => available <= 0
      ? '"$productName" se agotó. Quítalo del carrito para continuar.'
      : 'Solo quedan $available unidades de "$productName". '
            'Ajusta la cantidad en tu carrito.';

  @override
  String toString() => message;
}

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
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection('products');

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

    // Unidades pedidas por producto (un mismo producto puede venir en
    // varias líneas con distinta dedicatoria).
    final requested = <String, int>{};
    final names = <String, String>{};
    for (final item in items) {
      requested.update(
        item.product.id,
        (value) => value + item.quantity,
        ifAbsent: () => item.quantity,
      );
      names[item.product.id] = item.product.name;
    }

    final orderRef = _orders.doc();

    // La transacción revisa las existencias y crea el pedido al mismo
    // tiempo: si dos clientes compran la última unidad a la vez, solo
    // uno lo logra y nunca queda stock negativo.
    await _firestore.runTransaction((transaction) async {
      final stockUpdates = <DocumentReference<Map<String, dynamic>>, int>{};

      // 1) Primero todas las lecturas.
      for (final entry in requested.entries) {
        if (entry.key.trim().isEmpty) continue;
        final productRef = _products.doc(entry.key);
        final snapshot = await transaction.get(productRef);
        if (!snapshot.exists) continue;

        final data = snapshot.data()!;
        if (data['active'] == false) {
          throw OutOfStockException(
            productName: names[entry.key] ?? entry.key,
            available: 0,
          );
        }

        final stock = data['stock'];
        if (stock is! num) continue; // Sin límite de existencias.

        final available = stock.toInt();
        if (available < entry.value) {
          throw OutOfStockException(
            productName: names[entry.key] ?? entry.key,
            available: available,
          );
        }
        stockUpdates[productRef] = available - entry.value;
      }

      // 2) Después todas las escrituras.
      stockUpdates.forEach((productRef, newStock) {
        transaction.update(productRef, {'stock': newStock});
      });
      transaction.set(orderRef, payload);
    });

    return orderRef.id;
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
    final ref = _orders.doc(orderId);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      final current = snapshot.data()?['status'] as String? ?? 'pending';
      if (OrderRecord.isFinalStatus(current)) {
        throw StateError(
          'El pedido ya está ${OrderRecord.statusLabel(current).toLowerCase()} '
          'y no se puede cambiar.',
        );
      }
      transaction.update(ref, {'status': status});
    });
  }
}
