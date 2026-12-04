import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tienda_regalos/features/cart/cart_provider.dart';
import 'package:tienda_regalos/features/cart/cart_screen.dart';
import 'package:tienda_regalos/features/favorites/favorites_provider.dart';
import 'package:tienda_regalos/main.dart';
import 'package:tienda_regalos/repositories/order_repository.dart';
import 'package:tienda_regalos/repositories/product_repository.dart';

class _LocalProductRepository extends ProductRepository {
  _LocalProductRepository() : super(useLocalCatalog: true);
}

class _TestOrderRepository implements OrderRepository {
  List<CartItem>? savedItems;

  @override
  Future<String> createOrder(List<CartItem> items) async {
    savedItems = List.unmodifiable(items);
    return '00000000';
  }
}

class _FailingOrderRepository implements OrderRepository {
  @override
  Future<String> createOrder(List<CartItem> items) async {
    throw FirebaseException(
      plugin: 'cloud_firestore',
      message: 'Permission denied',
    );
  }
}

void main() {
  testWidgets('flujo de compra desde inicio hasta confirmación', (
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
          productRepository: _LocalProductRepository(),
          orderRepository: orderRepository,
        ),
      ),
    );

    expect(find.text('Detalles que cuentan historias'), findsOneWidget);
    await tester.tap(find.text('COMENZAR'));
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

    await tester.tap(find.text('Finalizar pedido'));
    await tester.pumpAndSettle();
    expect(find.text('PEDIDO LISTO'), findsOneWidget);
    expect(find.text('FOLIO 00000000'), findsOneWidget);
    expect(orderRepository.savedItems, hasLength(1));
    expect(orderRepository.savedItems!.single.recipient, 'Alex');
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
}
