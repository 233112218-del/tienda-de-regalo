# tienda_regalos

A Flutter gift catalog and shopping cart connected to Firebase Authentication and Cloud Firestore, with role-based access for normal users (`user`) and administrators (`admin`).

## Getting Started

```powershell
flutter pub get
flutter run
```

## Android

Para verificar la configuración y compilar una APK de prueba:

```powershell
flutter doctor -v
flutter build apk --debug
```

La APK resultante se genera en `build/app/outputs/flutter-apk/app-debug.apk`.

Para generar una APK release:

```powershell
flutter build apk --release
```

## Firebase Authentication & Roles

1. In Firebase Console, open **Authentication -> Sign-in method** and enable **Email/Password**.
2. Users who register inside the app are created in Firebase Auth and saved in Firestore under `users/{uid}` with `role: "user"`.
3. To grant **administrator** access to an account:
   - Create or register the user account first.
   - In **Firestore Database -> `users/{uid}`**, set the field `role` to `"admin"`.
   - Administrators see the **Panel de administrador** option to create/edit/activate/delete products and view/update all orders.
   - Normal users can browse the catalog, customize gifts, place orders, and check **Mis pedidos**.

## Firestore Rules

The app uses Cloud Firestore collections `users`, `products`, and `orders`. Deploy the Firestore rules with:

```powershell
firebase deploy --only firestore:rules
```
