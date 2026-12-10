import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/polka_dot_background.dart';
import '../../core/widgets/product_artwork.dart';
import '../../features/cart/cart_provider.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/product_repository.dart';
import '../admin/admin_panel_screen.dart';
import '../auth/auth_provider.dart';
import '../cart/cart_screen.dart';
import '../favorites/favorites_provider.dart';
import '../favorites/favorites_screen.dart';
import '../orders/my_orders_screen.dart';
import '../product_detail/product_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  // Las categorías vienen de Firestore (las crea el administrador).
  Stream<List<ProductCategory>>? _categoriesStream;

  final _searchController = TextEditingController();
  Stream<List<Product>>? _productsStream;
  String _query = '';
  String? _selectedCategory;

  List<Product> _visibleProducts(List<Product> products) =>
      products.where((product) {
        final matchesCategory =
            _selectedCategory == null || product.category == _selectedCategory;
        final search = _query.toLowerCase();
        final matchesSearch =
            product.name.toLowerCase().contains(search) ||
            product.category.toLowerCase().contains(search);
        return matchesCategory && matchesSearch;
      }).toList();

  FavoritesProvider? _favorites;

  @override
  void initState() {
    super.initState();
    // Se conecta después del primer cuadro para no notificar cambios
    // mientras Flutter está construyendo la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<AuthProvider>().user?.uid;
      _favorites = context.read<FavoritesProvider>()
        ..bindUser(uid)
        ..addListener(_showFavoritesError);
    });
  }

  void _showFavoritesError() {
    final favorites = _favorites;
    final error = favorites?.lastError;
    if (favorites == null || error == null || !mounted) return;
    favorites.clearError();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _productsStream ??= context.read<ProductRepository>().watchProducts();
    _categoriesStream ??= context.read<CategoryRepository>().watchCategories();
  }

  void _retryProducts() {
    setState(() {
      _productsStream = context.read<ProductRepository>().watchProducts();
    });
  }

  @override
  void dispose() {
    _favorites?.removeListener(_showFavoritesError);
    _searchController.dispose();
    super.dispose();
  }

  void _openFavorites() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const FavoritesScreen()));
  }

  void _openCart() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const CartScreen()));
  }

  void _openAdminPanel() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AdminPanelScreen()));
  }

  void _openMyOrders() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const MyOrdersScreen()));
  }

  Future<void> _signOut() async {
    context.read<CartProvider>().clear();
    context.read<FavoritesProvider>().clear();
    await context.read<AuthProvider>().signOut();
  }

  void _openAccountMenu() {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.lightBlue.withValues(alpha: 0.3),
                    child: Icon(
                      user.isAdmin
                          ? Icons.admin_panel_settings
                          : Icons.person_outline,
                      color: AppColors.navy,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName,
                          style: const TextStyle(
                            color: AppColors.navy,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (user.email.isNotEmpty)
                          Text(
                            user.email,
                            style: const TextStyle(
                              color: AppColors.blue,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: user.isAdmin
                          ? AppColors.gold
                          : AppColors.lightBlue.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.navy),
                    ),
                    child: Text(
                      user.role.label,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              if (user.isAdmin)
                ListTile(
                  leading: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: AppColors.navy,
                  ),
                  title: const Text('Panel de administrador'),
                  subtitle: const Text('Gestionar productos y pedidos'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openAdminPanel();
                  },
                ),
              ListTile(
                leading: const Icon(
                  Icons.favorite_border,
                  color: AppColors.navy,
                ),
                title: const Text('Mis favoritos'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openFavorites();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.navy,
                ),
                title: const Text('Mis pedidos'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openMyOrders();
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text(
                  'Cerrar sesión',
                  style: TextStyle(color: Colors.redAccent),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await _signOut();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        leading: Padding(
          padding: const EdgeInsets.only(left: 14),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _openAccountMenu,
            child: Tooltip(
              message: 'Cuenta',
              child: CircleAvatar(
                backgroundColor: auth.isAdmin ? AppColors.gold : Colors.white,
                child: Icon(
                  auth.isAdmin
                      ? Icons.admin_panel_settings
                      : Icons.person_outline,
                  color: AppColors.navy,
                ),
              ),
            ),
          ),
        ),
        title: TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value.trim()),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Buscar regalos',
            prefixIcon: const Icon(Icons.search),
            contentPadding: EdgeInsets.zero,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          if (auth.isAdmin)
            IconButton(
              tooltip: 'Panel de administrador',
              onPressed: _openAdminPanel,
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
          Consumer<CartProvider>(
            builder: (context, cart, _) => IconButton(
              tooltip: 'Carrito',
              onPressed: _openCart,
              icon: Badge(
                isLabelVisible: cart.itemCount > 0,
                label: Text('${cart.itemCount}'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: PolkaDotBackground(
        child: SafeArea(
          top: false,
          child: StreamBuilder<List<Product>>(
            stream: _productsStream,
            builder: (context, snapshot) {
          final allProducts = snapshot.data ?? const <Product>[];
          final countByCategory = <String, int>{};
          for (final product in allProducts) {
            countByCategory[product.category] =
                (countByCategory[product.category] ?? 0) + 1;
          }
          // Todo el contenido (categorías + productos) se desliza junto.
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Explora por categoría',
                      style: AppFonts.title(size: 22),
                    ),
                    const SizedBox(width: 10),
                    if (snapshot.hasData)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '${allProducts.length} '
                          '${allProducts.length == 1 ? 'producto' : 'productos'} en total',
                          style: const TextStyle(
                            color: AppColors.blue,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 130,
                child: StreamBuilder<List<ProductCategory>>(
                  stream: _categoriesStream,
                  builder: (context, categoriesSnapshot) {
                    final categories =
                        categoriesSnapshot.data ?? ProductCategory.defaults;
                    return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final category = categories[index].name;
                    final selected = category == _selectedCategory;
                    return SizedBox(
                      width: 76,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(40),
                        onTap: () => setState(
                          () => _selectedCategory = selected ? null : category,
                        ),
                        child: Column(
                          children: [
                            Badge(
                              isLabelVisible: snapshot.hasData,
                              backgroundColor: AppColors.navy,
                              textColor: Colors.white,
                              offset: const Offset(-2, 2),
                              label: Text('${countByCategory[category] ?? 0}'),
                              child: CircleAvatar(
                                radius: 32,
                                backgroundColor: selected
                                    ? AppColors.navy
                                    : Colors.white,
                                child: Icon(
                                  categories[index].icon,
                                  color:
                                      selected ? Colors.white : AppColors.blue,
                                  size: 28,
                                ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              category,
                              maxLines: 1,
                              style: const TextStyle(
                                color: AppColors.navy,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            if (snapshot.hasData)
                              Text(
                                '${countByCategory[category] ?? 0} '
                                '${(countByCategory[category] ?? 0) == 1 ? 'producto' : 'productos'}',
                                maxLines: 1,
                                style: const TextStyle(
                                  color: AppColors.blue,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                child: Text(
                  _selectedCategory ?? 'Detalles para regalar',
                  style: AppFonts.title(size: 22),
                ),
              ),
            ],
                ),
              ),
              Builder(
                builder: (context) {
                  if (snapshot.hasError) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: ErrorView(
                        title: 'No se pudieron cargar los productos',
                        error: snapshot.error,
                        onRetry: _retryProducts,
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  final products = _visibleProducts(snapshot.data!);
                  if (products.isEmpty) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          'No encontramos productos.',
                          style: TextStyle(color: AppColors.navy),
                        ),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.72,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            _ProductCard(product: products[index]),
                        childCount: products.length,
                      ),
                    ),
                  );
                },
              ),
            ],
          );
            },
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProductDetailScreen(product: product),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // La foto ocupa todo el ancho de la tarjeta, sin marco.
                  Expanded(
                    child: ColoredBox(
                      color: Colors.white,
                      child: SizedBox.expand(
                        child: ProductArtwork(
                          product: product,
                          icon: product.category == 'Ramos'
                              ? Icons.local_florist_outlined
                              : Icons.card_giftcard,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.title(size: 16, color: AppColors.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '\$${product.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppColors.goldInk,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      product.stock == null
                          ? 'Existencias sin límite'
                          : product.stock == 0
                          ? 'Agotado'
                          : 'Disponibles: ${product.stock}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: product.stock == 0
                            ? Colors.redAccent
                            : AppColors.ink,
                        fontSize: 11,
                        fontWeight: product.stock == 0
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: Consumer<FavoritesProvider>(
              builder: (context, favorites, _) {
                final isFavorite = favorites.isFavorite(product);
                return IconButton(
                  tooltip: isFavorite
                      ? 'Quitar de favoritos'
                      : 'Agregar a favoritos',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  onPressed: () =>
                      context.read<FavoritesProvider>().toggleFavorite(product),
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? Colors.pinkAccent : AppColors.navy,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.85),
                    shape: const CircleBorder(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
