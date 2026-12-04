# Guia paso a paso: Tienda de Regalos con Firebase

## 1. Objetivo

Esta guia documenta la integracion de Firebase en la aplicacion Flutter **Tienda de Regalos** y los siguientes pasos posibles:

- Registro e inicio de sesion de usuarios.
- Persistencia de datos con Cloud Firestore.
- CRUD de productos y pedidos.
- Imagenes con Firebase Storage.
- Favoritos asociados al usuario.
- Validaciones y reglas de seguridad.
- Generacion de una version APK para entregar.

### Estado conectado en la aplicacion

- Firebase ya se inicializa con la configuracion del proyecto.
- El catalogo escucha la coleccion `products` de Cloud Firestore. Si esta vacia, muestra los productos de ejemplo locales.
- Al finalizar una compra, guarda un documento en `orders` y muestra como folio el ID generado por Firestore.
- Las imagenes pueden ser assets locales o URLs HTTPS.
- Los favoritos siguen siendo locales. Registro, inicio de sesion, administracion de productos y Firebase Storage son ampliaciones descritas mas adelante, no funciones activas.
- Para completar la conexion, revisa las reglas de Firestore en la seccion 16. Esta version no inicia sesion y no debe usarse con reglas publicas en produccion.

El modelo esta en [product_model.dart](lib/models/product_model.dart), y las lecturas/escrituras en [product_repository.dart](lib/repositories/product_repository.dart) y [order_repository.dart](lib/repositories/order_repository.dart).

---

## 2. Antes de comenzar

Requisitos:

- Flutter instalado.
- Android Studio o VS Code.
- Cuenta de Google.
- Emulador Android o dispositivo fisico.
- Consola de Firebase disponible.

Verifica el proyecto:

```powershell
cd C:\Users\angel\tienda_regalos
flutter doctor
flutter analyze
flutter test
```

La prueba principal debe aprobar el flujo desde la pantalla inicial hasta la confirmacion del pedido.

---

## 3. Crear el proyecto Firebase

1. Abre Firebase Console.
2. Selecciona **Agregar proyecto**.
3. Escribe el nombre del proyecto.
4. Si no necesitas Google Analytics, desactivalo para simplificar el primer avance.
5. Crea el proyecto.
6. Selecciona **Crear aplicacion Android**.
7. Usa el mismo nombre de paquete que existe en el proyecto:

```text
com.example.tienda_regalos
```

8. Puedes verificar el nombre en [build.gradle.kts](android/app/build.gradle.kts).
9. Descarga el archivo `google-services.json`.
10. Copia el archivo en:

```text
android/app/google-services.json
```

> Importante: no subas claves privadas o archivos reales a repositorios publicos.

---

## 4. Instalar FlutterFire CLI

Ejecuta:

```powershell
dart pub global activate flutterfire_cli
flutterfire --version
```

Si el comando no se reconoce, agrega el directorio de ejecutables de Dart a la variable `PATH`, normalmente:

```text
C:\Users\TU_USUARIO\AppData\Local\Pub\Cache\bin
```

Abre una nueva terminal y configura FlutterFire:

```powershell
cd C:\Users\angel\tienda_regalos
flutterfire configure
```

Selecciona:

- El proyecto Firebase creado.
- Android como plataforma.

Este proceso genera el archivo:

```text
lib/firebase_options.dart
```

---

## 5. Agregar las dependencias

Instala:

```powershell
flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage
```

Opcional, para seleccionar imagenes:

```powershell
flutter pub add image_picker
```

Ejecuta:

```powershell
flutter pub get
```

---

## 6. Inicializar Firebase

Modifica [main.dart](lib/main.dart):

```dart
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
      ],
      child: const TiendaRegalosApp(),
    ),
  );
}
```

`AuthProvider` sera un provider nuevo que administrara el usuario actual.

---

## 7. Crear el proveedor de autenticacion

Crea [auth_provider.dart](lib/features/auth/auth_provider.dart):

```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _user;

  User? get user => _user;
  bool get isAuthenticated => _user != null;

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await credential.user?.updateDisplayName(name.trim());
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
```

Para el registro completo, tambien puede guardarse el perfil en Firestore:

```text
users/{uid}
  name
  email
  createdAt
```

Ejemplo de metodo:

```dart
await FirebaseFirestore.instance
    .collection('users')
    .doc(credential.user!.uid)
    .set({
  'name': name.trim(),
  'email': email.trim(),
  'createdAt': FieldValue.serverTimestamp(),
});
```

---

## 8. Crear las pantallas de acceso

Crea dos pantallas:

```text
lib/features/auth/login_screen.dart
lib/features/auth/register_screen.dart
```

En el login:

1. Mostrar campos de correo y contraseña.
2. Validar que ambos campos no esten vacios.
3. Llamar `AuthProvider.signIn`.
4. Mostrar un `CircularProgressIndicator`.
5. Capturar `FirebaseAuthException`.
6. Mostrar el error con `SnackBar`.
7. Navegar al catalogo si inicia sesion.

En el registro:

1. Solicitar nombre, correo y contraseña.
2. Validar correo y longitud minima de contraseña.
3. Llamar `AuthProvider.register`.
4. Crear el documento del usuario en `users/{uid}`.
5. Navegar al catalogo.

No se debe permitir que la app muestre datos reales de otra cuenta.

---

## 9. Definir la estructura de la base de datos

Base recomendada:

```text
users
  {uid}
    name
    email
    createdAt

products
  {productId}
    name
    category
    description
    price
    imageUrl
    active
    createdAt
    updatedAt

orders
  {orderId}
    items: [
      {
        productId,
        name,
        category,
        price,
        recipient,
        dedication
      }
    ]
    total
    status
    createdAt

favorites
  {uid}
    productIds
```

Una estructura sencilla para favoritos es:

```text
users/{uid}/favorites/{productId}
  productId
  addedAt
```

---

## 10. Convertir el modelo de producto

La aplicacion convierte documentos usando `Product.fromFirestore(id, data)` en [product_model.dart](lib/models/product_model.dart). Cada documento de `products` debe contener:

```text
name: Ramo Primavera (String)
category: Ramos (String)
description: Descripcion del producto (String)
price: 520 (Number)
imageUrl: assets/images/regalo_azul.png (String: asset o URL HTTPS)
active: true (Boolean, opcional; false oculta el producto)
```

---

## 11. Crear el repositorio de productos con Firestore

El catalogo usa `ProductRepository.watchProducts()` en [product_repository.dart](lib/repositories/product_repository.dart):

```dart
FirebaseFirestore.instance.collection('products').snapshots()
```

Los documentos con `active: false` se excluyen. Si la coleccion esta vacia se usan los productos locales de muestra; los errores de conexion o permisos se muestran en el catalogo. La app permite leer productos, pero no ofrece pantallas para crearlos o editarlos.

---

## 12. Crear datos iniciales

Puedes cargar los productos desde Firebase Console:

1. Abre **Firestore Database**.
2. Selecciona **Crear base de datos**.
3. Elige modo de prueba solo durante el desarrollo.
4. Selecciona la region mas cercana.
5. Crea la coleccion `products`.
6. Agrega un documento por producto.

Campos ejemplo:

```text
name: Ramo Primavera
category: Ramos
description: Un ramo lleno de color...
price: 520
imageUrl: assets/images/regalo_azul.png
active: true
```

Para insertar desde Dart:

```dart
await FirebaseFirestore.instance.collection('products').add({
  'name': 'Ramo Primavera',
  'category': 'Ramos',
  'description': 'Un ramo lleno de color...',
  'price': 520,
  'imageUrl': 'assets/images/regalo_azul.png',
  'active': true,
  'createdAt': FieldValue.serverTimestamp(),
  'updatedAt': FieldValue.serverTimestamp(),
});
```

---

## 13. Guardar pedidos

[order_repository.dart](lib/repositories/order_repository.dart) escribe un documento en `orders` al finalizar la compra. El carrito solo se vacia despues de que Firestore confirma la escritura; si la operacion falla, muestra el error y conserva los productos.

```dart
orders/{orderId}
  items: [{ productId, name, category, price, recipient, dedication }]
  total: 520.0
  status: pending
  createdAt: timestamp del servidor
```

El ID del documento se muestra como folio en la pantalla de confirmacion. Esta version procesa pedidos como invitado y no incorpora pagos ni autenticacion.

---

## 14. Implementar favoritos persistentes

Cada usuario puede guardar su favorito en:

```text
users/{uid}/favorites/{productId}
```

Ejemplo:

```dart
Future<void> toggleFavorite(Product product) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;

  final reference = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('favorites')
      .doc(product.id);

  final snapshot = await reference.get();

  if (snapshot.exists) {
    await reference.delete();
  } else {
    await reference.set({
      'productId': product.id,
      'addedAt': FieldValue.serverTimestamp(),
    });
  }
}
```

---

## 15. Implementar Firebase Storage

Activa Storage desde Firebase Console:

1. Abre **Storage**.
2. Selecciona **Empezar**.
3. Utiliza las reglas temporales solo durante el desarrollo.
4. Guarda las imagenes en:

```text
product_images/{productId}.jpg
```

Dependencia necesaria:

```powershell
flutter pub add image_picker
```

Ejemplo basico:

```dart
final picker = ImagePicker();
final image = await picker.pickImage(
  source: ImageSource.gallery,
  imageQuality: 80,
);

if (image == null) return;

final reference = FirebaseStorage.instance
    .ref()
    .child('product_images')
    .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

await reference.putData(
  await image.readAsBytes(),
  SettableMetadata(contentType: 'image/jpeg'),
);

final imageUrl = await reference.getDownloadURL();
```

El valor obtenido debe guardarse en el campo `imageUrl` del producto.

---

## 16. Configurar reglas de Firestore

Para probar la app actual como invitado, se pueden permitir lecturas publicas de productos y altas basicas de pedidos. En Firebase Console, publica reglas equivalentes a estas **solo para una demostracion**:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    match /users/{uid}/{document=**} {
      allow read, write: if request.auth != null
                         && request.auth.uid == uid;
    }

    match /products/{productId} {
      allow read: if true;
      allow write: if false;
    }

    match /orders/{orderId} {
      allow create: if request.resource.data.keys().hasOnly([
          'items', 'total', 'status', 'createdAt'
        ])
        && request.resource.data.keys().hasAll([
          'items', 'total', 'status', 'createdAt'
        ])
        && request.resource.data.items is list
        && request.resource.data.items.size() > 0
        && request.resource.data.total is number
        && request.resource.data.total >= 0
        && request.resource.data.status == 'pending'
        && request.resource.data.createdAt == request.time;
      allow read, update, delete: if false;
    }
  }
}
```

Estas reglas dejan que cualquier cliente de la app cree pedidos anonimos y no permiten leerlos despues. No las uses en produccion: habilita Firebase Authentication, asocia cada pedido a un usuario autenticado y limita la lectura a su propietario. Nunca publiques reglas con `allow read, write: if true`.

---

## 17. Configurar reglas de Storage

Ejemplo inicial:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /product_images/{fileName} {
      allow read: if true;
      allow write: if request.auth != null;
    }
  }
}
```

No dejes habilitado el acceso publico de escritura para una entrega final.

---

## 18. Mantener la compatibilidad con los assets locales

Durante la migracion:

1. El campo `imageAsset` puede contener temporalmente una ruta local.
2. El campo nuevo `imageUrl` puede contener una URL remota.
3. `ProductArtwork` debe decidir si recibe una URL o un asset local.

Ejemplo:

```dart
if (imageUrl.startsWith('http')) {
  return Image.network(imageUrl);
}

return Image.asset(imageUrl);
```

No elimines `assets/images/regalo_azul.png` hasta terminar la migracion.

---

## 19. Pruebas de la implementacion

Corre:

```powershell
flutter analyze
flutter test
flutter run
```

La app actual permite verificar:

- Cargar documentos de `products` y filtrar los inactivos.
- Mostrar el catalogo local si `products` esta vacia.
- Crear un documento de pedido en `orders` y usar su ID como folio.
- Mantener el carrito si Firestore rechaza el pedido.
- Mostrar imagenes locales o remotas.

Registro, favoritos persistentes, CRUD de productos, Storage y pagos requieren trabajo adicional.

Ejemplo de resultado esperado:

```text
Productos cargados desde Firestore
Pedido guardado en Firestore
Folio mostrado desde el ID del pedido
```

---

## 20. Corregir una advertencia del proyecto

En [catalog_screen.dart](lib/features/catalog/catalog_screen.dart), reemplaza:

```dart
withOpacity
```

por:

```dart
withValues(alpha: 0.85)
```

Despues ejecuta:

```powershell
dart format .
flutter analyze
```

---

## 21. Generar el APK

Antes de generar el APK:

1. Cambia el nombre mostrado de la app.
2. Define un Application ID unico si el profesor lo solicita.
3. Configura un icono.
4. Ejecuta pruebas.
5. Genera un APK de depuracion:

```powershell
flutter build apk --debug
```

Para generar una version optimizada:

```powershell
flutter build apk --release
```

El APK normalmente queda en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

---

## 22. Documentacion que debes entregar

Entrega una carpeta o documento PDF que incluya:

1. Portada.
2. Nombre del proyecto.
3. Integrantes.
4. Docente y materia.
5. Objetivo.
6. Problema que resuelve.
7. Tecnologias utilizadas.
8. Capturas de Firebase Console.
9. Estructura de `users`, `products` y `orders`.
10. Reglas de seguridad.
11. Funcionalidades implementadas.
12. Capturas de todas las pantallas.
13. Pruebas realizadas.
14. APK.
15. Codigo fuente completo.
16. Problemas encontrados y solucion.
17. Conclusiones.

---

## 23. Estructura sugerida del codigo

```text
lib/
  firebase_options.dart
  features/
    auth/
      auth_provider.dart
      login_screen.dart
      register_screen.dart
    cart/
      cart_provider.dart
      cart_screen.dart
    catalog/
      catalog_screen.dart
    confirmation/
      confirmation_screen.dart
    favorites/
      favorites_provider.dart
    product_detail/
      product_detail_screen.dart
  models/
    product_model.dart
  repositories/
    product_repository.dart
    order_repository.dart
  services/
    auth_service.dart
    storage_service.dart
```

Esta separacion permite mantener el codigo organizado y facilita explicar la arquitectura en la demostracion.
