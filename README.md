# tienda_regalos

A Flutter gift catalog and shopping cart connected to Firebase.

## Getting Started

```powershell
flutter pub get
flutter run
```

The app uses Cloud Firestore collections `products` and `orders`. Deploy the
Firestore rules with:

```powershell
firebase deploy --only firestore:rules
```
