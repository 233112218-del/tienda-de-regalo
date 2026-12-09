import 'package:cloud_firestore/cloud_firestore.dart';

class OrderItemRecord {
  const OrderItemRecord({
    required this.productId,
    required this.name,
    required this.category,
    required this.price,
    required this.recipient,
    required this.dedication,
    this.quantity = 1,
  });

  final String productId;
  final String name;
  final String category;
  final double price;
  final String recipient;
  final String dedication;
  final int quantity;

  factory OrderItemRecord.fromMap(Map<String, dynamic> map) {
    return OrderItemRecord(
      productId: map['productId'] as String? ?? '',
      name: map['name'] as String? ?? 'Producto',
      category: map['category'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      recipient: map['recipient'] as String? ?? '',
      dedication: map['dedication'] as String? ?? '',
      quantity: map['quantity'] is num && (map['quantity'] as num).toInt() > 0
          ? (map['quantity'] as num).toInt()
          : 1,
    );
  }
}

class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.items,
    required this.total,
    required this.status,
    this.userId,
    this.userEmail,
    this.userName,
    this.createdAt,
  });

  final String id;
  final List<OrderItemRecord> items;
  final double total;
  final String status;
  final String? userId;
  final String? userEmail;
  final String? userName;
  final DateTime? createdAt;

  static const availableStatuses = <String>[
    'pending',
    'preparing',
    'delivered',
    'cancelled',
  ];

  /// Estados finales: un pedido entregado o cancelado ya no puede cambiar.
  static const finalStatuses = <String>{'delivered', 'cancelled'};

  static bool isFinalStatus(String status) => finalStatuses.contains(status);

  bool get isLocked => isFinalStatus(status);

  static String statusLabel(String status) {
    return switch (status) {
      'pending' => 'Pendiente',
      'preparing' => 'Preparando',
      'delivered' => 'Entregado',
      'cancelled' => 'Cancelado',
      _ => status,
    };
  }

  factory OrderRecord.fromFirestore(String id, Map<String, dynamic> data) {
    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(OrderItemRecord.fromMap)
              .toList()
        : <OrderItemRecord>[];

    final rawCreatedAt = data['createdAt'];
    final createdAt = rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null;

    return OrderRecord(
      id: id,
      items: items,
      total: (data['total'] as num?)?.toDouble() ?? 0,
      status: data['status'] as String? ?? 'pending',
      userId: data['userId'] as String?,
      userEmail: data['userEmail'] as String?,
      userName: data['userName'] as String?,
      createdAt: createdAt,
    );
  }
}
