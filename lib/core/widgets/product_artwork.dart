import 'package:flutter/material.dart';

import '../../models/product_model.dart';
import '../theme/app_theme.dart';

class ProductArtwork extends StatelessWidget {
  const ProductArtwork({
    required this.product,
    this.icon = Icons.card_giftcard,
    super.key,
  });

  final Product product;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final image = product.imageAsset;

    if (image.startsWith('http://') || image.startsWith('https://')) {
      return Image.network(
        image,
        fit: BoxFit.contain,
        // En la versión web, si el servidor de imágenes no permite leer la
        // foto directamente (CORS), la muestra con una etiqueta <img>.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: _errorBuilder,
      );
    }

    return Image.asset(image, fit: BoxFit.contain, errorBuilder: _errorBuilder);
  }

  Widget _errorBuilder(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) => Icon(icon, size: 72, color: AppColors.navy);
}
