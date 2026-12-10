import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tienda_regalos/features/cart/cart_provider.dart';
import 'package:tienda_regalos/features/cart/cart_screen.dart';
import 'package:tienda_regalos/features/favorites/favorites_provider.dart';
import 'package:tienda_regalos/main.dart';
import 'package:tienda_regalos/models/app_user.dart';
import 'package:tienda_regalos/models/order_model.dart';
import 'package:tienda_regalos/repositories/auth_repository.dart';
import 'package:tienda_regalos/repositories/category_repository.dart';
import 'package:tienda_regalos/repositories/order_repository.dart';
import 'package:tienda_regalos/repositories/product_repository.dart';

class _LocalProductRepository extends ProductRepository {
  _LocalProductRepository() : super(useLocalCatalog: true);
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({AppUser? initialUser}) : _currentUser = initialUser;

  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;

  @override
  Stream<AppUser?> watchAuthState() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    _currentUser = AppUser(
      uid: 'user-1',
      name: 'Cliente Prueba',
      email: email.trim(),
      role: email.contains('admin') ? UserRole.admin : UserRole.user,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _currentUser = AppUser(
      uid: 'user-new',
      name: name.trim(),
      email: email.trim(),
      role: UserRole.user,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }
}

class _TestOrderRepository implements OrderRepository {
  List<CartItem>? savedItems;
  String? savedUserId;

  @override
  Future<String> createOrder(
    List<CartItem> items, {
    String? userId,
    String? userEmail,
    String? userName,
  }) async {
    savedItems = List.unmodifiable(items);
    savedUserId = userId;
    return '00000000';
  }

  @override
  Stream<List<OrderRecord>> watchUserOrders(String userId) =>
      const Stream.empty();

  @override
  Stream<List<OrderRecord>> watchAllOrders() => const Stream.empty();

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {}
}

class _FailingOrderRepository implements OrderRepository {
  @override
  Future<String> createOrder(
    List<CartItem> items, {
    String? userId,
    String? userEmail,
    String? userName,
  }) async {
    throw FirebaseException(
      plugin: 'cloud_firestore',
      message: 'Permission denied',
    );
  }

  @override
  Stream<List<OrderRecord>> watchUserOrders(String userId) =>
      const Stream.empty();

  @override
  Stream<List<OrderRecord>> watchAllOrders() => const Stream.empty();

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {}
}

void main() {
  testWidgets('flujo de compra desde inicio de sesión hasta confirmación', (
    tester,
  ) async {
    final orderRepository = _TestOrderRepository();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CartProvider()),
          ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ],
        child: TiendaRegalosApp(
          authRepository: _FakeAuthRepository(),
          productRepository: _LocalProductRepository(),
          orderRepository: orderRepository,
          categoryRepository: CategoryRepository(useDefaultsOnly: true),
        ),
      ),
    );

    expect(find.text('Detalles que cuentan historias'), findsOneWidget);
    await tester.tap(find.text('COMENZAR'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'cliente@tienda.com',
    );
    await tester.enterText(find.byType(TextFormField).last, '123456');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Explora por categoría'), findsOneWidget);

    await tester.ensureVisible(find.text('Ramo Primavera'));
    await tester.tap(find.text('Ramo Primavera'));
    await tester.pumpAndSettle();
    expect(find.text('Dedicatoria:'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Alex');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Para: Alex'), findsOneWidget);
    expect(find.text('Total:'), findsOneWidget);

    await tester.tap(find.byTooltip('Agregar una unidad'));
    await tester.pumpAndSettle();
    expect(find.text('Subtotal: \$1040.00'), findsOneWidget);
    expect(find.text('\$1040.00'), findsOneWidget);

    await tester.tap(find.text('Finalizar pedido'));
    await tester.pumpAndSettle();
    expect(find.text('PEDIDO LISTO'), findsOneWidget);
    expect(find.text('FOLIO 00000000'), findsOneWidget);
    expect(orderRepository.savedItems, hasLength(1));
    expect(orderRepository.savedItems!.single.recipient, 'Alex');
    expect(orderRepository.savedItems!.single.quantity, 2);
    expect(orderRepository.savedUserId, 'user-1');

    // Desde la confirmación se puede regresar al catálogo.
    expect(find.text('Volver al carrito'), findsOneWidget);
    await tester.tap(find.text('Ir al inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Explora por categoría'), findsOneWidget);
    expect(find.text('PEDIDO LISTO'), findsNothing);
  });

  testWidgets('conserva el carrito cuando Firestore rechaza el pedido', (
    tester,
  ) async {
    final cart = CartProvider()
      ..addItem(
        _LocalProductRepository().getProducts().first,
        recipient: 'Alex',
        dedication: '',
      );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CartProvider>.value(value: cart),
          Provider<OrderRepository>.value(value: _FailingOrderRepository()),
          Provider<CategoryRepository>.value(
            value: CategoryRepository(useDefaultsOnly: true),
          ),
        ],
        child: const MaterialApp(home: CartScreen()),
      ),
    );

    await tester.tap(find.text('Finalizar pedido'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No se pudo guardar el pedido en Firebase'),
      findsOneWidget,
    );
    expect(cart.items, hasLength(1));
  });

  testWidgets('permite agregar más productos directamente desde el carrito', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final productRepo = _LocalProductRepository();
    final cart = CartProvider()
      ..addItem(
        productRepo.getProducts().first,
        recipient: 'Alex',
        dedication: 'Con cariño',
      );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CartProvider>.value(value: cart),
          Provider<ProductRepository>.value(value: productRepo),
          Provider<OrderRepository>.value(value: _TestOrderRepository()),
          Provider<CategoryRepository>.value(
            value: CategoryRepository(useDefaultsOnly: true),
          ),
        ],
        child: const MaterialApp(home: CartScreen()),
      ),
    );

    expect(find.text('Ramo Primavera'), findsOneWidget);

    await tester.tap(find.byTooltip('Agregar otro igual'));
    await tester.pumpAndSettle();
    // El mismo regalo (mismo destinatario y dedicatoria) se suma a la
    // misma línea: 1 línea con 2 unidades.
    expect(cart.items, hasLength(1));
    expect(cart.itemCount, 2);
    expect(find.text('\$1040.00'), findsOneWidget);

    await tester.tap(find.text('Agregar más productos'));
    await tester.pumpAndSettle();

    expect(find.text('Agregar productos al carrito'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Cartera Clásica');
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Elegir'));
    await tester.pumpAndSettle();
    expect(find.text('Personalizar regalo'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Sofía');
    await tester.tap(find.text('Agregar al carrito'));
    await tester.pumpAndSettle();

    expect(cart.items, hasLength(2));
    expect(cart.itemCount, 3);
    expect(find.text('Cartera Clásica'), findsOneWidget);
    expect(find.text('Para: Sofía'), findsOneWidget);
    expect(find.text('\$1420.00'), findsOneWidget);
  });
}
