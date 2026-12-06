import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/product_artwork.dart';
import '../../models/app_user.dart';
import '../../repositories/order_repository.dart';
import '../auth/auth_provider.dart';
import 'cart_provider.dart';
import '../confirmation/confirmation_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isSubmitting = false;

  AppUser? _currentUserOrNull() {
    try {
      return context.read<AuthProvider>().user;
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _checkout(CartProvider cart) async {
    if (_isSubmitting || cart.items.isEmpty) return;

    setState(() => _isSubmitting = true);
    try {
      final user = _currentUserOrNull();
      final orderId = await context.read<OrderRepository>().createOrder(
        cart.items,
        userId: user?.uid,
        userEmail: user?.email,
        userName: user?.displayName,
      );
      if (!mounted) return;

      cart.clear();
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ConfirmationScreen(orderId: orderId)),
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No se pudo guardar el pedido en Firebase: '
            '${error.message ?? error.code}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final items = cart.items;
    return Scaffold(
      appBar: AppBar(title: const Text('Tu carrito')),
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _CartShapes())),
          if (items.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Tu carrito está esperando un detalle especial.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: AppColors.navy, width: 1.5),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: ProductArtwork(product: item.product),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.product.name,
                              style: const TextStyle(
                                color: AppColors.navy,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text('Para: ${item.recipient}'),
                            if (item.dedication.isNotEmpty)
                              Text(
                                '“${item.dedication}”',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              'Precio unitario: '
                              '\$${item.product.price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: AppColors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Subtotal: '
                              '\$${(item.product.price * item.quantity).toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: AppColors.navy,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Quitar una unidad',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => cart.decreaseQuantity(item),
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    color: AppColors.navy,
                                  ),
                                ),
                                Text(
                                  '${item.quantity}',
                                  style: const TextStyle(
                                    color: AppColors.navy,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Agregar una unidad',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => cart.increaseQuantity(item),
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Quitar producto',
                        onPressed: () => cart.removeItem(item),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.navy, width: 1.5),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.fromLTRB(
          22,
          18,
          22,
          12 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total:',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '\$${cart.totalPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: items.isEmpty
                    ? null
                    : _isSubmitting
                    ? null
                    : () => _checkout(cart),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Finalizar pedido'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartShapes extends CustomPainter {
  const _CartShapes();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.blue.withValues(alpha: 0.18);
    final topLeft = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.42, 0)
      ..cubicTo(size.width * 0.3, 34, size.width * 0.23, 52, 0, 45)
      ..close();
    final bottomRight = Path()
      ..moveTo(size.width, size.height)
      ..lineTo(size.width * 0.56, size.height)
      ..cubicTo(
        size.width * 0.74,
        size.height - 44,
        size.width * 0.83,
        size.height - 28,
        size.width,
        size.height - 56,
      )
      ..close();
    canvas
      ..drawPath(topLeft, paint)
      ..drawPath(bottomRight, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
