import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/error_messages.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/polka_dot_background.dart';
import '../../models/category_model.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/image_storage_repository.dart';
import '../../repositories/order_repository.dart';
import '../../repositories/product_repository.dart';
import '../auth/auth_provider.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  // Nombres de las categorías actuales; se actualizan desde Firestore.
  List<String> _categories =
      ProductCategory.defaults.map((category) => category.name).toList();
  Stream<List<ProductCategory>>? _categoriesStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _categoriesStream ??= context.read<CategoryRepository>().watchCategories();
  }

  Future<void> _openProductDialog([Product? existing]) async {
    // El formulario vive en su propio widget (_ProductFormDialog), que
    // libera sus controladores en dispose(), cuando el diálogo ya terminó
    // su animación de cierre. Antes se liberaban aquí mismo y la app
    // fallaba con "_dependents.isEmpty is not true".
    final saved = await showDialog<Product>(
      context: context,
      builder: (_) =>
          _ProductFormDialog(existing: existing, categories: _categories),
    );

    if (saved == null || !mounted) return;

    try {
      await context.read<ProductRepository>().saveProduct(saved);
      if (!mounted) return;
      _showSnackBar('Producto guardado correctamente.');
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('No se pudo guardar el producto. ${friendlyError(error)}');
    }
  }

  Future<void> _confirmDeleteProduct(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Seguro que deseas eliminar "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await context.read<ProductRepository>().deleteProduct(product.id);
      if (!mounted) return;
      _showSnackBar('Producto eliminado.');
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('No se pudo eliminar el producto. ${friendlyError(error)}');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Panel de administrador')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Acceso restringido. Se requiere una cuenta de administrador.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.navy, fontSize: 16),
            ),
          ),
        ),
      );
    }

    return StreamBuilder<List<ProductCategory>>(
      stream: _categoriesStream,
      builder: (context, categoriesSnapshot) {
    final categoryList = categoriesSnapshot.data ?? ProductCategory.defaults;
    _categories = categoryList.map((category) => category.name).toList();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Panel de administrador'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppColors.gold,
            tabs: [
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Productos'),
              Tab(icon: Icon(Icons.receipt_long_outlined), text: 'Pedidos'),
              Tab(icon: Icon(Icons.category_outlined), text: 'Categorías'),
            ],
          ),
        ),
        body: PolkaDotBackground(
          child: TabBarView(
            children: [
              _ProductsTab(
                categories: _categories,
                onEdit: _openProductDialog,
                onDelete: _confirmDeleteProduct,
                onToggleActive: (product, value) async {
                  try {
                    await context.read<ProductRepository>().setProductActive(
                      product.id,
                      value,
                    );
                  } catch (error) {
                    if (mounted) {
                      _showSnackBar('No se pudo actualizar el estado. ${friendlyError(error)}');
                    }
                  }
                },
              ),
              _OrdersTab(
                onStatusChanged: (orderId, status) async {
                  try {
                    await context.read<OrderRepository>().updateOrderStatus(
                      orderId,
                      status,
                    );
                    if (mounted) {
                      _showSnackBar('Estado del pedido actualizado.');
                    }
                  } catch (error) {
                    if (mounted) {
                      _showSnackBar('No se pudo actualizar el pedido. ${friendlyError(error)}');
                    }
                  }
                },
              ),
              _CategoriesTab(categories: categoryList),
            ],
          ),
        ),
        floatingActionButton: Builder(
          builder: (context) => FloatingActionButton.extended(
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.navy,
            onPressed: () => _openProductDialog(),
            icon: const Icon(Icons.add),
            label: const Text(
              'Nuevo producto',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
      },
    );
  }
}

/// Pestaña donde el administrador crea y borra categorías.
class _CategoriesTab extends StatefulWidget {
  const _CategoriesTab({required this.categories});

  final List<ProductCategory> categories;

  @override
  State<_CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<_CategoriesTab> {
  late final Stream<List<Product>> _productsStream;

  @override
  void initState() {
    super.initState();
    // Para contar cuántos productos tiene cada categoría.
    _productsStream = context.read<ProductRepository>().watchAllProducts();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addCategory() async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _NewCategoryDialog(
        existingNames: widget.categories.map((c) => c.name).toList(),
      ),
    );
    if (result == null || !mounted) return;
    final (name, iconKey) = result;
    try {
      await context.read<CategoryRepository>().addCategory(
        name: name,
        iconKey: iconKey,
      );
      if (mounted) _showSnackBar('Categoría "$name" creada.');
    } catch (error) {
      if (mounted) {
        _showSnackBar('No se pudo crear la categoría. ${friendlyError(error)}');
      }
    }
  }

  Future<void> _deleteCategory(ProductCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar categoría'),
        content: Text('¿Seguro que quieres eliminar "${category.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<CategoryRepository>().deleteCategory(category.id);
      if (mounted) _showSnackBar('Categoría eliminada.');
    } catch (error) {
      if (mounted) {
        _showSnackBar('No se pudo eliminar la categoría. ${friendlyError(error)}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Product>>(
      stream: _productsStream,
      builder: (context, snapshot) {
        final counts = <String, int>{};
        for (final product in snapshot.data ?? const <Product>[]) {
          counts[product.category] = (counts[product.category] ?? 0) + 1;
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.categories.length} categorías',
                    style: AppFonts.title(size: 20),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _addCategory,
                  icon: const Icon(Icons.add),
                  label: const Text('Nueva categoría'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final category in widget.categories)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.lightBlue,
                    child: Icon(category.icon, color: AppColors.navy),
                  ),
                  title: Text(
                    category.name,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text('${counts[category.name] ?? 0} productos'),
                  // Solo se puede borrar una categoría vacía, para no dejar
                  // productos sin categoría.
                  trailing: (counts[category.name] ?? 0) > 0
                      ? const Tooltip(
                          message: 'Tiene productos: muévelos antes de borrarla',
                          child: Icon(Icons.lock_outline, color: Colors.grey),
                        )
                      : IconButton(
                          tooltip: 'Eliminar categoría',
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          onPressed: () => _deleteCategory(category),
                        ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Diálogo para crear una categoría: nombre + ícono.
class _NewCategoryDialog extends StatefulWidget {
  const _NewCategoryDialog({required this.existingNames});

  final List<String> existingNames;

  @override
  State<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<_NewCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  String _iconKey = 'regalo';

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Escribe el nombre de la categoría.';
    if (name.length > 20) return 'Máximo 20 caracteres.';
    final exists = widget.existingNames.any(
      (existing) => existing.toLowerCase() == name.toLowerCase(),
    );
    if (exists) return 'Ya existe una categoría con ese nombre.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva categoría'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  hintText: 'Ej. Peluches',
                ),
                validator: _validateName,
              ),
              const SizedBox(height: 16),
              const Text(
                'Ícono',
                style: TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in ProductCategory.iconOptions.entries)
                    ChoiceChip(
                      label: Icon(
                        entry.value,
                        color: _iconKey == entry.key
                            ? Colors.white
                            : AppColors.navy,
                      ),
                      selected: _iconKey == entry.key,
                      selectedColor: AppColors.navy,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _iconKey = entry.key),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop((_nameCtrl.text.trim(), _iconKey));
          },
          child: const Text('Crear'),
        ),
      ],
    );
  }
}

class _ProductsTab extends StatefulWidget {
  const _ProductsTab({
    required this.categories,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleActive,
  });

  final List<String> categories;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onDelete;
  final void Function(Product product, bool active) onToggleActive;

  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab> {
  late final Stream<List<Product>> _stream;
  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _category; // null = todas

  @override
  void initState() {
    super.initState();
    // El stream se crea una sola vez para no reconectar a Firestore
    // cada vez que el admin escribe en el buscador.
    _stream = context.read<ProductRepository>().watchAllProducts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Quita acentos y mayúsculas para que "sueter" encuentre "Suéter".
  static String _normalize(String text) {
    const from = 'áéíóúüñÁÉÍÓÚÜÑ';
    const to = 'aeiouunaeiouun';
    var result = text.toLowerCase();
    for (var i = 0; i < from.length; i++) {
      result = result.replaceAll(from[i], to[i]);
    }
    return result.trim();
  }

  List<Product> _filter(List<Product> products) {
    final query = _normalize(_query);
    return products.where((product) {
      final matchesCategory =
          _category == null || product.category == _category;
      final matchesName =
          query.isEmpty || _normalize(product.name).contains(query);
      return matchesCategory && matchesName;
    }).toList();
  }

  Widget _buildFilters(List<Product> all, int shown) {
    final counts = <String, int>{};
    for (final product in all) {
      counts[product.category] = (counts[product.category] ?? 0) + 1;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Buscar producto por nombre',
              prefixIcon: const Icon(Icons.search, color: AppColors.navy),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpiar búsqueda',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('Todas (${all.length})'),
                    selected: _category == null,
                    onSelected: (_) => setState(() => _category = null),
                  ),
                ),
                for (final category in widget.categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('$category (${counts[category] ?? 0})'),
                      selected: _category == category,
                      onSelected: (selected) => setState(
                        () => _category = selected ? category : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Mostrando $shown de ${all.length} productos',
            style: const TextStyle(color: AppColors.blue, fontSize: 13),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onEdit = widget.onEdit;
    final onDelete = widget.onDelete;
    final onToggleActive = widget.onToggleActive;

    return StreamBuilder<List<Product>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            title: 'No se pudieron cargar los productos',
            error: snapshot.error,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allProducts = snapshot.data!;
        if (allProducts.isEmpty) {
          return const Center(
            child: Text(
              'No hay productos registrados en Firestore.',
              style: TextStyle(color: AppColors.navy, fontSize: 16),
            ),
          );
        }

        final products = _filter(allProducts);
        return Column(
          children: [
            _buildFilters(allProducts, products.length),
            Expanded(
              child: products.isEmpty
                  ? const Center(
                      child: Text(
                        'Ningún producto coincide con la búsqueda.',
                        style: TextStyle(color: AppColors.navy, fontSize: 16),
                      ),
                    )
                  : ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
          itemCount: products.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final product = products[index];
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.navy, width: 1.3),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                title: Text(
                  product.name,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  '${product.category} • \$${product.price.toStringAsFixed(2)}'
                  ' • ${product.stock == null ? 'Sin límite registrado' : '${product.stock} disponibles'}'
                  '${product.active ? '' : ' • Inactivo'}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: product.active,
                      onChanged: (value) => onToggleActive(product, value),
                    ),
                    IconButton(
                      tooltip: 'Editar',
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.blue,
                      ),
                      onPressed: () => onEdit(product),
                    ),
                    IconButton(
                      tooltip: 'Eliminar',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.redAccent,
                      ),
                      onPressed: () => onDelete(product),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
            ),
          ],
        );
      },
    );
  }
}

class _OrdersTab extends StatelessWidget {
  const _OrdersTab({required this.onStatusChanged});

  final void Function(String orderId, String status) onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final stream = context.read<OrderRepository>().watchAllOrders();

    return StreamBuilder<List<OrderRecord>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            title: 'No se pudieron cargar los pedidos',
            error: snapshot.error,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final orders = snapshot.data!;
        if (orders.isEmpty) {
          return const Center(
            child: Text(
              'Aún no hay pedidos registrados.',
              style: TextStyle(color: AppColors.navy, fontSize: 16),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: orders.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final order = orders[index];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.navy, width: 1.3),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Folio ${order.id.toUpperCase()}',
                          style: const TextStyle(
                            color: AppColors.navy,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      if (order.isLocked)
                        Chip(
                          avatar: Icon(
                            order.status == 'delivered'
                                ? Icons.check_circle
                                : Icons.cancel,
                            size: 18,
                            color: order.status == 'delivered'
                                ? Colors.green
                                : Colors.redAccent,
                          ),
                          label: Text(OrderRecord.statusLabel(order.status)),
                          backgroundColor: Colors.white,
                        )
                      else
                        DropdownButton<String>(
                          value:
                              OrderRecord.availableStatuses.contains(order.status)
                              ? order.status
                              : 'pending',
                          items: OrderRecord.availableStatuses
                              .map(
                                (status) => DropdownMenuItem(
                                  value: status,
                                  child: Text(OrderRecord.statusLabel(status)),
                                ),
                              )
                              .toList(),
                          onChanged: (value) async {
                            if (value == null || value == order.status) return;
                            if (OrderRecord.isFinalStatus(value)) {
                              final confirmar = await showDialog<bool>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                  title: Text(
                                    'Marcar como '
                                    '${OrderRecord.statusLabel(value).toLowerCase()}',
                                  ),
                                  content: const Text(
                                    'Después ya no podrás cambiar el estado '
                                    'de este pedido. ¿Quieres continuar?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, false),
                                      child: const Text('Cancelar'),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, true),
                                      child: const Text('Sí, continuar'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmar != true) return;
                            }
                            onStatusChanged(order.id, value);
                          },
                        ),
                    ],
                  ),
                  if ((order.userEmail ?? '').isNotEmpty)
                    Text(
                      'Cliente: ${order.userName?.isNotEmpty == true ? '${order.userName} (${order.userEmail})' : order.userEmail}',
                      style: const TextStyle(color: AppColors.blue),
                    ),
                  const SizedBox(height: 6),
                  ...order.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '• ${item.name} × ${item.quantity} (Para: ${item.recipient})'
                        ' — Subtotal: '
                        '\$${(item.price * item.quantity).toStringAsFixed(2)}',
                      ),
                    ),
                  ),
                  const Divider(height: 18),
                  Text(
                    'Total: \$${order.total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ProductFormDialog extends StatefulWidget {
  const _ProductFormDialog({required this.categories, this.existing});

  final Product? existing;
  final List<String> categories;

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController nameCtrl;
  late final TextEditingController descCtrl;
  late final TextEditingController priceCtrl;
  late final TextEditingController stockCtrl;
  late final TextEditingController imageCtrl;
  late String category;
  late bool active;

  final _imageStorage = ImageStorageRepository();
  bool _uploading = false;

  /// Abre la galería (o el explorador de archivos en Windows y web),
  /// sube la foto elegida a Firebase Storage y pone su URL en el campo.
  Future<void> _pickAndUploadImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked == null) return; // El admin canceló.

    setState(() => _uploading = true);
    try {
      final bytes = await picked.readAsBytes();
      final url = await _imageStorage.uploadProductImage(
        bytes,
        fileName: picked.name,
        contentType: picked.mimeType,
      );
      if (!mounted) return;
      imageCtrl.text = url; // La vista previa se actualiza sola.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Imagen subida. Revisa la vista previa.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo subir la imagen. ${friendlyError(error)}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    nameCtrl = TextEditingController(text: existing?.name ?? '');
    descCtrl = TextEditingController(text: existing?.description ?? '');
    priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(0) : '',
    );
    stockCtrl = TextEditingController(
      text: existing != null ? existing.stock?.toString() ?? '' : '0',
    );
    imageCtrl = TextEditingController(
      text: existing?.imageAsset ?? 'assets/images/regalo_azul.png',
    );
    category =
        existing != null && widget.categories.contains(existing.category)
        ? existing.category
        : widget.categories.first;
    active = existing?.active ?? true;
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
    stockCtrl.dispose();
    imageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Nuevo producto' : 'Editar producto',
        style: const TextStyle(
          color: AppColors.navy,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Ingresa un nombre.'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: widget.categories
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => category = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Precio'),
                validator: (value) {
                  final parsed = double.tryParse(value?.trim() ?? '');
                  if (parsed == null || parsed < 0) {
                    return 'Ingresa un precio válido.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Unidades disponibles',
                  helperText: 'Déjalo vacío para no limitar existencias.',
                ),
                validator: (value) {
                  final rawValue = value?.trim() ?? '';
                  if (rawValue.isEmpty) return null;
                  final parsed = int.tryParse(rawValue);
                  if (parsed == null || parsed < 0) {
                    return 'Ingresa una cantidad entera igual o mayor a 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Descripción'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Ingresa una descripción.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: imageCtrl,
                decoration: const InputDecoration(
                  labelText: 'Imagen (asset o URL)',
                  helperText:
                      'Ej. assets/images/ramo.jpg o https://sitio.com/foto.jpg',
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _uploading ? null : _pickAndUploadImage,
                  icon: _uploading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    _uploading ? 'Subiendo imagen…' : 'Elegir foto y subir',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Vista previa en vivo: se actualiza mientras el admin escribe.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: imageCtrl,
                builder: (context, value, _) =>
                    _ImagePreview(path: value.text.trim()),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Producto activo'),
                value: active,
                onChanged: (value) => setState(() => active = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          // Mientras se sube la foto no se puede guardar, para no guardar
          // el producto sin su URL.
          onPressed: _uploading
              ? null
              : () {
            if (!formKey.currentState!.validate()) return;
            Navigator.of(context).pop(
              Product(
                id: widget.existing?.id ?? '',
                name: nameCtrl.text.trim(),
                category: category,
                description: descCtrl.text.trim(),
                price: double.parse(priceCtrl.text.trim()),
                imageAsset: imageCtrl.text.trim(),
                active: active,
                stock: int.tryParse(stockCtrl.text.trim()),
              ),
            );
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// Vista previa de la imagen del producto dentro del formulario del admin.
class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (path.isEmpty) {
      content = const _PreviewMessage(
        icon: Icons.image_outlined,
        text: 'Escribe la ruta o URL para ver la imagen aquí.',
      );
    } else if (path.startsWith('http://') || path.startsWith('https://')) {
      content = Image.network(
        path,
        fit: BoxFit.contain,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : const Center(child: CircularProgressIndicator()),
        errorBuilder: (context, error, stackTrace) => const _PreviewMessage(
          icon: Icons.broken_image_outlined,
          text: 'No se pudo cargar la URL. Usa un enlace directo a la imagen '
              '(que termine en .jpg o .png).',
        ),
      );
    } else {
      content = Image.asset(
        path,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const _PreviewMessage(
          icon: Icons.broken_image_outlined,
          text: 'No se encontró la imagen. Revisa que la ruta sea exacta '
              '(con extensión) y que el archivo esté en assets/images.',
        ),
      );
    }

    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(8),
      child: content,
    );
  }
}

class _PreviewMessage extends StatelessWidget {
  const _PreviewMessage({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.navy),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.navy, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
