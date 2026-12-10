import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Convierte un error técnico en un mensaje claro para el usuario.
///
/// El error original se imprime en la consola (debugPrint) para que el
/// equipo de desarrollo pueda revisarlo, pero nunca se muestra en pantalla.
String friendlyError(Object error) {
  debugPrint('Error: $error');

  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' ||
      'unauthorized' =>
        'No tienes permiso para realizar esta acción.',
      'bucket-not-found' ||
      'project-not-found' =>
        'Firebase Storage no está activado en el proyecto.',
      'quota-exceeded' =>
        'Se alcanzó el límite de almacenamiento de Firebase.',
      'canceled' => 'Se canceló la subida de la imagen.',
      'unavailable' ||
      'network-request-failed' ||
      'deadline-exceeded' =>
        'No hay conexión con el servidor. Revisa tu internet e intenta de nuevo.',
      'unauthenticated' => 'Tu sesión expiró. Vuelve a iniciar sesión.',
      'not-found' => 'El elemento que buscas ya no existe.',
      'aborted' ||
      'failed-precondition' =>
        'Alguien más modificó este elemento. Intenta de nuevo.',
      _ => 'Ocurrió un problema con el servidor. Intenta de nuevo.',
    };
  }

  // Errores con mensaje pensado para el usuario (por ejemplo, el bloqueo
  // de pedidos entregados o cancelados).
  if (error is StateError) return error.message;

  if (error is FormatException) {
    return 'Algunos datos guardados no tienen el formato correcto.';
  }

  return 'Ocurrió un error inesperado. Intenta de nuevo.';
}
