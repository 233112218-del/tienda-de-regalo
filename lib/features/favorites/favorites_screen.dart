import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/polka_dot_background.dart';
import '../../core/widgets/product_artwork.dart';
import '../../models/product_model.dart';
import '../../repositories/product_repository.dart';
import '../product_detail/product_detail_screen.dart';
import 'favorites_provider.dart';

/// Lista de productos que el usuario marcó con el corazón.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  Stream<List<Product>>? _productsStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _productsStream ??= context.read<ProductRepository>().watchProducts();
  }

  @override
  Widget build(BuildContext context) {
    final favoriteIds = context.watch<FavoritesProvider>().favoriteProductIds;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis favoritos')),
      body: PolkaDotBackground(
        child: StreamBuilder<List<Product>>(
          stream: _productsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ErrorView(
                title: 'No se pudieron cargar tus favoritos',
                error: snapshot.error,
                onRetry: () => setState(() {
                  _productsStream =
                      context.read<ProductRepository>().watchProducts();
                }),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final favorites = snapshot.data!
                .where((product) => favoriteIds.contains(product.id))
                .toList();

            if (favorites.isEmpty) {
              return const _Message(
                icon: Icons.favorite_border,
                text:
                    'Aún no tienes favoritos.\n'
                    'Toca el corazón de un regalo para guardarlo aquí.',
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: favorites.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _FavoriteTile(product: favorites[index]),
            );
          },
        ),
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final soldOut = product.stock == 0;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.navy, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(product: product),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.lightBlue.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(8),
                child: ProductArtwork(product: product),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${product.category} • \$${product.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppColors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (soldOut)
                      const Text(
                        'Agotado',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Quitar de favoritos',
                onPressed: () =>
                    context.read<FavoritesProvider>().toggleFavorite(product),
                icon: const Icon(Icons.favorite, color: Colors.pinkAccent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: AppColors.navy),
            const SizedBox(height: 14),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
