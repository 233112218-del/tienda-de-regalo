import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/product_model.dart';
import '../../repositories/favorites_repository.dart';

/// Favoritos del usuario con sesión iniciada.
///
/// Con un [FavoritesRepository] los favoritos se guardan en Firestore y
/// se conservan al cerrar la app o cambiar de dispositivo. Sin
/// repositorio (por ejemplo en las pruebas) funcionan solo en memoria.
class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider({FavoritesRepository? repository})
    : _repository = repository;

  final FavoritesRepository? _repository;
  final Set<String> _favoriteProductIds = <String>{};
  StreamSubscription<Set<String>>? _subscription;
  String? _uid;
  String? _lastError;

  Set<String> get favoriteProductIds => Set.unmodifiable(_favoriteProductIds);

  /// Último error al guardar un favorito; la interfaz lo muestra y luego
  /// llama a [clearError].
  String? get lastError => _lastError;

  bool isFavorite(Product product) => _favoriteProductIds.contains(product.id);

  /// Conecta los favoritos con el usuario que inició sesión. Llamarlo
  /// varias veces con el mismo uid no hace nada.
  void bindUser(String? uid) {
    if (uid == _uid) return;
    _subscription?.cancel();
    _subscription = null;
    _uid = uid;
    _favoriteProductIds.clear();

    final repository = _repository;
    if (uid != null && repository != null) {
      _subscription = repository
          .watchFavoriteIds(uid)
          .listen(
            (ids) {
              _favoriteProductIds
                ..clear()
                ..addAll(ids);
              notifyListeners();
            },
            onError: (Object error) {
              _lastError = 'No se pudieron cargar tus favoritos.';
              notifyListeners();
            },
          );
    }
    notifyListeners();
  }

  Future<void> toggleFavorite(Product product) async {
    final wasFavorite = _favoriteProductIds.contains(product.id);

    // Se actualiza la pantalla de inmediato y luego se guarda en Firebase.
    if (wasFavorite) {
      _favoriteProductIds.remove(product.id);
    } else {
      _favoriteProductIds.add(product.id);
    }
    notifyListeners();

    final repository = _repository;
    final uid = _uid;
    if (repository == null || uid == null) return;

    try {
      if (wasFavorite) {
        await repository.removeFavorite(uid, product.id);
      } else {
        await repository.addFavorite(uid, product.id);
      }
    } catch (_) {
      // Si falla, se regresa al estado anterior y se avisa al usuario.
      if (wasFavorite) {
        _favoriteProductIds.add(product.id);
      } else {
        _favoriteProductIds.remove(product.id);
      }
      _lastError = 'No se pudo guardar el favorito. Revisa tu conexión.';
      notifyListeners();
    }
  }

  void clearError() {
    _lastError = null;
  }

  /// Se usa al cerrar sesión: deja de escuchar y vacía la lista.
  void clear() {
    _subscription?.cancel();
    _subscription = null;
    _uid = null;
    _favoriteProductIds.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
