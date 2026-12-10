import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tienda_regalos/features/cart/cart_provider.dart';
import 'package:tienda_regalos/features/favorites/favorites_provider.dart';
import 'package:tienda_regalos/main.dart';
import 'package:tienda_regalos/models/app_user.dart';
import 'package:tienda_regalos/models/order_model.dart';
import 'package:tienda_regalos/repositories/auth_repository.dart';
import 'package:tienda_regalos/repositories/category_repository.dart';
import 'package:tienda_regalos/repositories/order_repository.dart';
import 'package:tienda_regalos/repositories/product_repository.dart';

class _InMemoryAuthRepository implements AuthRepository {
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
    if (password != 'secreto123') {
      throw const AuthException('Correo o contraseña incorrectos.');
    }
    final isAdmin = email.trim().toLowerCase() == 'admin@tienda.com';
    _currentUser = AppUser(
      uid: isAdmin ? 'admin-uid' : 'user-uid',
      name: isAdmin ? 'Admin Tienda' : 'Usuario Normal',
      email: email.trim(),
      role: isAdmin ? UserRole.admin : UserRole.user,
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
      uid: 'registered-uid',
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

class _StubOrderRepository implements OrderRepository {
  @override
  Future<String> createOrder(
    List<CartItem> items, {
    String? userId,
    String? userEmail,
    String? userName,
  }) async => 'ord-1';

  @override
  Stream<List<OrderRecord>> watchUserOrders(String userId) => Stream.value(
    [
      OrderRecord(
        id: 'ord-1',
        items: const [
          OrderItemRecord(
            productId: 'ramo-azul',
            name: 'Ramo Azul',
            category: 'Ramos',
            price: 460,
            recipient: 'Sofía',
            dedication: 'Feliz día',
          ),
        ],
        total: 460,
        status: 'pending',
        userId: userId,
        userEmail: 'cliente@tienda.com',
        userName: 'Usuario Normal',
      ),
    ],
  );

  @override
  Stream<List<OrderRecord>> watchAllOrders() => Stream.value(const []);

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {}
}

Widget _buildTestApp(AuthRepository authRepository) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => CartProvider()),
      ChangeNotifierProvider(create: (_) => FavoritesProvider()),
    ],
    child: TiendaRegalosApp(
      authRepository: authRepository,
      productRepository: ProductRepository(useLocalCatalog: true),
      orderRepository: _StubOrderRepository(),
      categoryRepository: CategoryRepository(useDefaultsOnly: true),
    ),
  );
}

void main() {
  testWidgets('muestra error con credenciales inválidas', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp(_InMemoryAuthRepository()));
    await tester.tap(find.text('COMENZAR'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'cliente@tienda.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'incorrecta');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });

  testWidgets('usuario normal no ve panel admin y puede cerrar sesión', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp(_InMemoryAuthRepository()));
    await tester.tap(find.text('COMENZAR'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'cliente@tienda.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'secreto123');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Panel de administrador'), findsNothing);

    await tester.tap(find.byTooltip('Cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Usuario Normal'), findsOneWidget);
    expect(find.text('Usuario'), findsOneWidget);
    expect(find.text('Panel de administrador'), findsNothing);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });

  testWidgets('administrador accede al panel de administración', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp(_InMemoryAuthRepository()));
    await tester.tap(find.text('COMENZAR'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'admin@tienda.com');
    await tester.enterText(find.byType(TextFormField).last, 'secreto123');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Panel de administrador'), findsOneWidget);
    await tester.tap(find.byTooltip('Panel de administrador'));
    await tester.pumpAndSettle();

    expect(find.text('Panel de administrador'), findsOneWidget);
    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('Pedidos'), findsOneWidget);
    expect(find.text('Nuevo producto'), findsOneWidget);
  });

  testWidgets('permite registrar un usuario nuevo como rol normal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp(_InMemoryAuthRepository()));
    await tester.tap(find.text('COMENZAR'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Regístrate'));
    await tester.pumpAndSettle();
    expect(find.text('Crear cuenta'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ana López');
    await tester.enterText(fields.at(1), 'ana@tienda.com');
    await tester.enterText(fields.at(2), 'clave123');
    await tester.enterText(fields.at(3), 'clave123');
    await tester.tap(find.text('Registrarme'));
    await tester.pumpAndSettle();

    expect(find.text('Explora por categoría'), findsOneWidget);
    expect(find.byTooltip('Panel de administrador'), findsNothing);
  });
}
