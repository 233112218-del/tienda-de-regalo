import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/error_messages.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/product_artwork.dart';
import '../../models/app_user.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/order_repository.dart';
import '../../repositories/product_repository.dart';
import '../auth/auth_provider.dart';
import '../confirmation/confirmation_screen.dart';
import 'cart_provider.dart';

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

  ProductRepository _productRepositoryOrFallback() {
    try {
      return context.read<ProductRepository>();
    } on ProviderNotFoundException {
      return ProductRepository(useLocalCatalog: true);
    }
  }

  Future<void> _openAddProductSheet() async {
    final addedProductName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddProductSheet(
        productRepository: _productRepositoryOrFallback(),
      ),
    );

    if (addedProductName != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Se agregó "$addedProductName" al carrito.')),
        );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _addOneMore(CartProvider cart, CartItem item) {
    final added = cart.increaseQuantity(item);
    if (!added) _showMessage(stockLimitMessage(item.product));
  }

  void _addSameGift(CartProvider cart, CartItem item) {
    final added = cart.addItem(
      item.product,
      recipient: item.recipient,
      dedication: item.dedication,
    );
    if (!added) _showMessage(stockLimitMessage(item.product));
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
    } on OutOfStockException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No se pudo guardar el pedido. ${friendlyError(error)}',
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
      appBar: AppBar(
        title: const Text('Tu carrito'),
        actions: [
          IconButton(
            tooltip: 'Agregar más productos',
            onPressed: _openAddProductSheet,
            icon: const Icon(Icons.add_shopping_cart),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _CartShapes())),
          if (items.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Tu carrito está esperando un detalle especial.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        backgroundColor: Colors.white,
                        side: const BorderSide(
                          color: AppColors.navy,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                      onPressed: _openAddProductSheet,
                      icon: const Icon(Icons.add_shopping_cart),
                      label: const Text(
                        'Agregar productos',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              itemCount: items.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == items.length) {
                  return Center(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        backgroundColor: Colors.white,
                        side: const BorderSide(
                          color: AppColors.navy,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                      onPressed: _openAddProductSheet,
                      icon: const Icon(Icons.add_shopping_cart),
                      label: const Text(
                        'Agregar más productos',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                }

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
                                  onPressed: () => _addOneMore(cart, item),
                                  icon: Icon(
                                    Icons.add_circle_outline,
                                    color: cart.canAddMore(item.product)
                                        ? AppColors.navy
                                        : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Agregar otro igual',
                        onPressed: () => _addSameGift(cart, item),
                        icon: Icon(
                          Icons.add_circle_outline,
                          color: cart.canAddMore(item.product)
                              ? AppColors.blue
                              : Colors.grey,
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

class _AddProductSheet extends StatefulWidget {
  const _AddProductSheet({required this.productRepository});

  final ProductRepository productRepository;

  @override
  State<_AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends State<_AddProductSheet> {
  late Stream<List<Product>> _productsStream;
  late Stream<List<ProductCategory>> _categoriesStream;
  final _searchController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _recipientController = TextEditingController();
  final _dedicationController = TextEditingController();

  String _query = '';
  String _selectedCategory = 'Todos';
  Product? _selectedProduct;

  @override
  void initState() {
    super.initState();
    _productsStream = widget.productRepository.watchProducts();
    _categoriesStream = context.read<CategoryRepository>().watchCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _recipientController.dispose();
    _dedicationController.dispose();
    super.dispose();
  }

  List<Product> _filterProducts(List<Product> products) {
    final search = _query.toLowerCase();
    return products.where((product) {
      final matchesCategory =
          _selectedCategory == 'Todos' || product.category == _selectedCategory;
      final matchesSearch =
          search.isEmpty ||
          product.name.toLowerCase().contains(search) ||
          product.category.toLowerCase().contains(search);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _confirmAdd() {
    final product = _selectedProduct;
    if (product == null || !_formKey.currentState!.validate()) return;

    final added = context.read<CartProvider>().addItem(
      product,
      recipient: _recipientController.text.trim(),
      dedication: _dedicationController.text.trim(),
    );
    if (!added) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(stockLimitMessage(product))));
      return;
    }
    Navigator.of(context).pop(product.name);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.beige,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
                child: Row(
                  children: [
                    if (_selectedProduct != null)
                      IconButton(
                        tooltip: 'Volver al catálogo',
                        onPressed: () => setState(() {
                          _selectedProduct = null;
                          _recipientController.clear();
                          _dedicationController.clear();
                        }),
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppColors.navy,
                        ),
                      ),
                    Expanded(
                      child: Text(
                        _selectedProduct == null
                            ? 'Agregar productos al carrito'
                            : 'Personalizar regalo',
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: AppColors.navy),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _selectedProduct == null
                    ? _buildCatalogPicker()
                    : _buildPersonalizeForm(_selectedProduct!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCatalogPicker() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: const InputDecoration(
              hintText: 'Buscar regalo...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: StreamBuilder<List<ProductCategory>>(
            stream: _categoriesStream,
            builder: (context, categoriesSnapshot) {
              final categories = [
                'Todos',
                ...(categoriesSnapshot.data ?? ProductCategory.defaults)
                    .map((category) => category.name),
              ];
              return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              final selected = category == _selectedCategory;
              return ChoiceChip(
                label: Text(category),
                selected: selected,
                selectedColor: AppColors.navy,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.navy,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() => _selectedCategory = category),
              );
            },
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<List<Product>>(
            stream: _productsStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return ErrorView(
                  title: 'No se pudieron cargar los productos',
                  error: snapshot.error,
                  onRetry: () => setState(() {
                    _productsStream = widget.productRepository.watchProducts();
                  }),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final cart = context.watch<CartProvider>();
              final products = _filterProducts(snapshot.data!);
              if (products.isEmpty) {
                return const Center(
                  child: Text(
                    'No encontramos productos.',
                    style: TextStyle(color: AppColors.navy),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                itemCount: products.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final product = products[index];
                  final available = cart.canAddMore(product);
                  return Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                      side: const BorderSide(color: AppColors.navy, width: 1.2),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: available
                          ? () => setState(() => _selectedProduct = product)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.lightBlue.withValues(
                                  alpha: 0.35,
                                ),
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
                                      fontSize: 15,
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
                                  if (!available)
                                    Text(
                                      product.stock == 0
                                          ? 'Agotado'
                                          : 'Ya tienes todas las disponibles',
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: available
                                  ? () => setState(
                                      () => _selectedProduct = product,
                                    )
                                  : null,
                              child: const Text('Elegir'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalizeForm(Product product) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.navy, width: 1.3),
            ),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: ProductArtwork(product: product),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${product.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppColors.blue,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _recipientController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Para:',
              hintText: 'Nombre de quien recibe el regalo',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Escribe para quién es el regalo.'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _dedicationController,
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Dedicatoria (opcional):',
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _confirmAdd,
              child: const Text('Agregar al carrito'),
            ),
          ),
        ],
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
