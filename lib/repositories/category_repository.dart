import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/category_model.dart';

/// Lee y guarda las categorías de productos en Firestore.
class CategoryRepository {
  CategoryRepository({FirebaseFirestore? firestore, this.useDefaultsOnly = false})
    : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  /// En pruebas: no usa Firebase y devuelve las categorías iniciales.
  final bool useDefaultsOnly;

  CollectionReference<Map<String, dynamic>> get _categories =>
      (_firestore ?? FirebaseFirestore.instance).collection('categories');

  /// Categorías en tiempo real, ordenadas. Si todavía no hay ninguna en
  /// Firestore, devuelve las iniciales (Ramos, Carteras, Bolsos y Ropa).
  Stream<List<ProductCategory>> watchCategories() {
    if (useDefaultsOnly) return Stream.value(ProductCategory.defaults);
    return _categories.snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) return ProductCategory.defaults;
      final list = snapshot.docs
          .map((doc) => ProductCategory.fromFirestore(doc.id, doc.data()))
          .where((category) => category.name.isNotEmpty)
          .toList();
      list.sort((a, b) => a.order.compareTo(b.order));
      return list;
    });
  }

  /// La primera vez que el admin cambia algo, guarda las categorías
  /// iniciales para que no desaparezcan al crear la primera nueva.
  Future<void> _ensureDefaultsSaved() async {
    final existing = await _categories.limit(1).get();
    if (existing.docs.isNotEmpty) return;
    final batch = (_firestore ?? FirebaseFirestore.instance).batch();
    for (final category in ProductCategory.defaults) {
      batch.set(_categories.doc(category.id), category.toMap());
    }
    await batch.commit();
  }

  Future<void> addCategory({required String name, required String iconKey}) async {
    if (useDefaultsOnly) return;
    await _ensureDefaultsSaved();
    await _categories.add({
      'name': name.trim(),
      'icon': iconKey,
      // Las nuevas van al final de la lista.
      'order': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteCategory(String id) async {
    if (useDefaultsOnly) return;
    await _ensureDefaultsSaved();
    await _categories.doc(id).delete();
  }
}
