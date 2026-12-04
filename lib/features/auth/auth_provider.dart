import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/app_user.dart';
import '../../repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository, AppUser? initialUser})
    : _repository = repository ?? FirebaseAuthRepository(),
      _user = initialUser,
      _isInitializing = initialUser == null {
    _subscription = _repository.watchAuthState().listen(
      (user) {
        _user = user;
        _isInitializing = false;
        notifyListeners();
      },
      onError: (_) {
        _isInitializing = false;
        notifyListeners();
      },
    );
  }

  final AuthRepository _repository;
  StreamSubscription<AppUser?>? _subscription;

  AppUser? _user;
  bool _isInitializing;
  bool _isSubmitting = false;

  AppUser? get user => _user;
  bool get isInitializing => _isInitializing;
  bool get isSubmitting => _isSubmitting;
  bool get isAuthenticated => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;

  Future<void> signIn({required String email, required String password}) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      _user = await _repository.signIn(email: email, password: password);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      _user = await _repository.register(
        name: name,
        email: email,
        password: password,
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> sendPasswordResetEmail(String email) =>
      _repository.sendPasswordResetEmail(email);

  Future<void> signOut() async {
    await _repository.signOut();
    _user = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
