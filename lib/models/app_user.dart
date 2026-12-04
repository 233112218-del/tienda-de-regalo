enum UserRole {
  admin,
  user;

  String get value => switch (this) {
    UserRole.admin => 'admin',
    UserRole.user => 'user',
  };

  String get label => switch (this) {
    UserRole.admin => 'Administrador',
    UserRole.user => 'Usuario',
  };

  static UserRole fromString(String? raw) {
    if (raw != null && raw.trim().toLowerCase() == 'admin') {
      return UserRole.admin;
    }
    return UserRole.user;
  }
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;

  bool get isAdmin => role == UserRole.admin;

  String get displayName {
    if (name.trim().isNotEmpty) return name.trim();
    if (email.contains('@')) return email.split('@').first;
    return 'Usuario';
  }
}
