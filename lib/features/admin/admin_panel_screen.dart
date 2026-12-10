import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/error_messages.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/polka_dot_background.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import '../../repositories/order_repository.dart';
import '../../repositories/product_repository.dart';
import '../auth/auth_provider.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  static const _categories = ['Ramos', 'Carteras', 'Bolsos', 'Ropa'];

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

    return DefaultTabController(
      length: 2,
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
            ],
          ),
        ),
        body: PolkaDotBackground(
          child: TabBarView(
            children: [
              _ProductsTab(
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
  }
}

class _ProductsTab extends StatelessWidget {
  const _ProductsTab({
    required this.onEdit,
    required this.onDelete,
    required this.onToggleActive,
  });

  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onDelete;
  final void Function(Product product, bool active) onToggleActive;

  @override
  Widget build(BuildContext context) {
    final stream = context.read<ProductRepository>().watchAllProducts();

    return StreamBuilder<List<Product>>(
      stream: stream,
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

        final products = snapshot.data!;
        if (products.isEmpty) {
          return const Center(
            child: Text(
              'No hay productos registrados en Firestore.',
              style: TextStyle(color: AppColors.navy, fontSize: 16),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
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
          onPressed: () {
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
