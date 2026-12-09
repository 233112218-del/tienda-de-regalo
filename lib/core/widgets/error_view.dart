import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/error_messages.dart';

/// Pantalla de error amigable con botón opcional para reintentar.
class ErrorView extends StatelessWidget {
  const ErrorView({
    required this.title,
    required this.error,
    this.onRetry,
    super.key,
  });

  /// Qué falló, por ejemplo: "No se pudieron cargar los productos".
  final String title;

  /// Error original; se traduce a un mensaje entendible.
  final Object? error;

  /// Si se indica, muestra el botón "Reintentar".
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 64, color: AppColors.navy),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              friendlyError(error ?? 'Error desconocido'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.navy, fontSize: 14),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
