enum UserRole { patient, staff, admin }

class AppUser {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final bool active;

  /// True for a clinic-created account until the patient replaces the
  /// temporary password the clinic issued. The mobile app blocks the main
  /// layout until this is cleared.
  final bool mustChangePassword;

  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    this.role = UserRole.patient,
    this.active = true,
    this.mustChangePassword = false,
  });

  bool get isStaff => role != UserRole.patient;

  AppUser copyWith({
    String? name,
    UserRole? role,
    bool? active,
    bool? mustChangePassword,
  }) {
    return AppUser(
      id: id,
      email: email,
      name: name ?? this.name,
      role: role ?? this.role,
      active: active ?? this.active,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }

  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    return AppUser(
      id: id,
      email: map['email'] as String? ?? '',
      name: map['name'] as String? ?? '',
      role: _roleFromString(map['role'] as String?),
      active: map['active'] as bool? ?? true,
      mustChangePassword: map['mustChangePassword'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'email': email,
        'name': name,
        'role': role.name,
        'active': active,
        'mustChangePassword': mustChangePassword,
      };

  static UserRole _roleFromString(String? value) {
    for (final role in UserRole.values) {
      if (role.name == value) return role;
    }
    return UserRole.patient;
  }
}
