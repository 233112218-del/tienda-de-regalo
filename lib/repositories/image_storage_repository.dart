import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

/// Sube imágenes de productos a Firebase Storage y devuelve su URL pública.
///
/// La URL se guarda en Firestore (campo `imageUrl` del producto), así que
/// los productos nuevos muestran su foto sin volver a compilar la app.
class ImageStorageRepository {
  ImageStorageRepository({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  /// Tamaño máximo permitido (también lo revisan las reglas de Storage).
  static const maxBytes = 5 * 1024 * 1024;

  Future<String> uploadProductImage(
    Uint8List bytes, {
    required String fileName,
    String? contentType,
  }) async {
    if (bytes.length > maxBytes) {
      throw StateError('La imagen pesa más de 5 MB. Elige una más ligera.');
    }

    // Nombre único y sin caracteres raros: así no hay problemas con
    // espacios, acentos o ñ, y dos fotos con el mismo nombre no chocan.
    final safeName = fileName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9._-]'), '_');
    final path =
        'products/${DateTime.now().millisecondsSinceEpoch}_$safeName';

    final ref = _storage.ref(path);
    await ref.putData(
      bytes,
      SettableMetadata(contentType: contentType ?? _guessContentType(safeName)),
    );
    return ref.getDownloadURL();
  }

  static String _guessContentType(String name) {
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }
}
