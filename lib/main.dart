import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/auth_provider.dart';
import 'features/cart/cart_provider.dart';
import 'features/favorites/favorites_provider.dart';
import 'features/splash/splash_screen.dart';
import 'firebase_options.dart';
import 'repositories/auth_repository.dart';
import 'repositories/category_repository.dart';
import 'repositories/favorites_repository.dart';
import 'repositories/order_repository.dart';
import 'repositories/product_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(
          create: (_) =>
              FavoritesProvider(repository: FirestoreFavoritesRepository()),
        ),
      ],
      child: const TiendaRegalosApp(),
    ),
  );
}

class TiendaRegalosApp extends StatelessWidget {
  const TiendaRegalosApp({
    super.key,
    this.authRepository,
    this.productRepository,
    this.orderRepository,
    this.categoryRepository,
  });

  final AuthRepository? authRepository;
  final ProductRepository? productRepository;
  final OrderRepository? orderRepository;
  final CategoryRepository? categoryRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(repository: authRepository),
        ),
        Provider<ProductRepository>.value(
          value: productRepository ?? ProductRepository(),
        ),
        Provider<OrderRepository>.value(
          value: orderRepository ?? FirestoreOrderRepository(),
        ),
        Provider<CategoryRepository>.value(
          value: categoryRepository ?? CategoryRepository(),
        ),
      ],
      child: MaterialApp(
        title: 'Tienda de Regalos',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        home: const SplashScreen(),
      ),
    );
  }
}
