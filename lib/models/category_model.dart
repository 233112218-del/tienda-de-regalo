import 'package:flutter/material.dart';

/// Categoría de productos. Se guarda en la colección `categories` de
/// Firestore para que el administrador pueda crearlas desde la app.
class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.order,
  });

  final String id;
  final String name;

  /// Clave del ícono (ver [iconOptions]). Se guarda como texto porque
  /// Firestore no puede guardar un `IconData`.
  final String iconKey;

  /// Posición en la lista (menor = aparece primero).
  final int order;

  IconData get icon => iconOptions[iconKey] ?? Icons.card_giftcard;

  /// Íconos que el administrador puede elegir al crear una categoría.
  static const Map<String, IconData> iconOptions = {
    'flor': Icons.local_florist_outlined,
    'cartera': Icons.account_balance_wallet_outlined,
    'bolso': Icons.shopping_bag_outlined,
    'ropa': Icons.checkroom_outlined,
    'peluche': Icons.toys_outlined,
    'joya': Icons.diamond_outlined,
    'dulce': Icons.cake_outlined,
    'taza': Icons.coffee_outlined,
    'perfume': Icons.spa_outlined,
    'libro': Icons.menu_book_outlined,
    'globo': Icons.celebration_outlined,
    'regalo': Icons.card_giftcard,
  };

  /// Categorías iniciales. Se usan mientras la colección está vacía y se
  /// guardan en Firestore la primera vez que el admin agrega o borra una.
  static const defaults = <ProductCategory>[
    ProductCategory(id: 'ramos', name: 'Ramos', iconKey: 'flor', order: 0),
    ProductCategory(
      id: 'carteras',
      name: 'Carteras',
      iconKey: 'cartera',
      order: 1,
    ),
    ProductCategory(id: 'bolsos', name: 'Bolsos', iconKey: 'bolso', order: 2),
    ProductCategory(id: 'ropa', name: 'Ropa', iconKey: 'ropa', order: 3),
  ];

  factory ProductCategory.fromFirestore(String id, Map<String, dynamic> data) {
    final name = data['name'];
    final icon = data['icon'];
    final order = data['order'];
    return ProductCategory(
      id: id,
      name: name is String ? name.trim() : id,
      iconKey: icon is String ? icon : 'regalo',
      order: order is num ? order.toInt() : 0,
    );
  }

  Map<String, dynamic> toMap() => {'name': name, 'icon': iconKey, 'order': order};
}
