import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

abstract interface class AuthRepository {
  Stream<AppUser?> watchAuthState();

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  });

  Future<void> sendPasswordResetEmail(String email);

  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  Stream<AppUser?> watchAuthState() {
    return _auth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      return _loadUserProfile(firebaseUser, createIfMissing: false);
    });
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthException('No se pudo obtener la sesión del usuario.');
      }
      return await _loadUserProfile(firebaseUser, createIfMissing: true);
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error), code: error.code);
    } on FirebaseException catch (error) {
      throw AuthException(
        error.message ?? 'No se pudo cargar tu perfil en Firebase.',
        code: error.code,
      );
    }
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthException('No se pudo crear la cuenta.');
      }

      await firebaseUser.updateDisplayName(trimmedName);

      // Los registros desde la app siempre inician con rol normal ('user').
      // Para otorgar rol 'admin', actualiza users/{uid}.role en Firebase Console.
      await _users.doc(firebaseUser.uid).set({
        'name': trimmedName,
        'email': trimmedEmail,
        'role': UserRole.user.value,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return AppUser(
        uid: firebaseUser.uid,
        name: trimmedName,
        email: trimmedEmail,
        role: UserRole.user,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error), code: error.code);
    } on FirebaseException catch (error) {
      throw AuthException(
        error.message ?? 'No se pudo guardar tu perfil en Firestore.',
        code: error.code,
      );
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error), code: error.code);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  Future<AppUser> _loadUserProfile(
    User firebaseUser, {
    required bool createIfMissing,
  }) async {
    final claimIsAdmin = await _hasAdminClaim(firebaseUser);
    final email = firebaseUser.email ?? '';
    final fallbackName = (firebaseUser.displayName ?? '').trim().isNotEmpty
        ? firebaseUser.displayName!.trim()
        : (email.contains('@') ? email.split('@').first : 'Usuario');

    try {
      final docRef = _users.doc(firebaseUser.uid);
      final snapshot = await docRef.get();

      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data()!;
        final storedRole = UserRole.fromString(data['role'] as String?);
        final resolvedRole = claimIsAdmin ? UserRole.admin : storedRole;
        final storedName = (data['name'] as String?)?.trim() ?? '';
        final storedEmail = (data['email'] as String?)?.trim() ?? '';

        return AppUser(
          uid: firebaseUser.uid,
          name: storedName.isNotEmpty ? storedName : fallbackName,
          email: storedEmail.isNotEmpty ? storedEmail : email,
          role: resolvedRole,
        );
      }

      if (createIfMissing) {
        await docRef.set({
          'name': fallbackName,
          'email': email,
          'role': UserRole.user.value,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseException {
      // Si Firestore no responde o aún no existe el documento, conserva la sesión básica.
    }

    return AppUser(
      uid: firebaseUser.uid,
      name: fallbackName,
      email: email,
      role: claimIsAdmin ? UserRole.admin : UserRole.user,
    );
  }

  Future<bool> _hasAdminClaim(User firebaseUser) async {
    try {
      final token = await firebaseUser.getIdTokenResult();
      final claims = token.claims;
      if (claims == null) return false;
      return claims['admin'] == true ||
          (claims['role'] is String &&
              (claims['role'] as String).toLowerCase() == 'admin');
    } catch (_) {
      return false;
    }
  }

  static String _mapFirebaseError(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => 'Correo o contraseña incorrectos.',
      'invalid-email' => 'El formato del correo electrónico no es válido.',
      'email-already-in-use' =>
        'Ya existe una cuenta registrada con este correo.',
      'weak-password' =>
        'La contraseña es muy débil. Usa al menos 6 caracteres.',
      'user-disabled' => 'Esta cuenta ha sido deshabilitada.',
      'too-many-requests' =>
        'Demasiados intentos. Intenta de nuevo en unos minutos.',
      'network-request-failed' =>
        'Sin conexión a internet. Verifica tu red e intenta de nuevo.',
      'operation-not-allowed' =>
        'Habilita Correo y contraseña en Firebase Authentication.',
      _ => error.message ?? 'Error de autenticación (${error.code}).',
    };
  }
}
