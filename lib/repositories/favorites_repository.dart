import 'package:cloud_firestore/cloud_firestore.dart';

/// Guarda los favoritos de cada usuario en Firestore, en
/// `users/{uid}/favorites/{productId}`. Las reglas de seguridad ya
/// permiten que cada usuario lea y escriba solo sus propios favoritos.
abstract interface class FavoritesRepository {
  Stream<Set<String>> watchFavoriteIds(String uid);

  Future<void> addFavorite(String uid, String productId);

  Future<void> removeFavorite(String uid, String productId);
}

class FirestoreFavoritesRepository implements FavoritesRepository {
  FirestoreFavoritesRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _favorites(String uid) =>
      _firestore.collection('users').doc(uid).collection('favorites');

  @override
  Stream<Set<String>> watchFavoriteIds(String uid) {
    return _favorites(
      uid,
    ).snapshots().map((snapshot) => snapshot.docs.map((d) => d.id).toSet());
  }

  @override
  Future<void> addFavorite(String uid, String productId) {
    return _favorites(
      uid,
    ).doc(productId).set({'createdAt': FieldValue.serverTimestamp()});
  }

  @override
  Future<void> removeFavorite(String uid, String productId) {
    return _favorites(uid).doc(productId).delete();
  }
}
