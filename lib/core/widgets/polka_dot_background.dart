import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class PolkaDotBackground extends StatelessWidget {
  const PolkaDotBackground({
    required this.child,
    this.showBottomGradient = false,
    super.key,
  });

  final Widget child;
  final bool showBottomGradient;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Fondo crema liso: ya no se dibujan puntos para no competir con
        // las fotos de los productos.
        const ColoredBox(color: AppColors.beige),
        if (showBottomGradient)
          const Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: 0.34,
              widthFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00315F9B), AppColors.navy],
                  ),
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}
