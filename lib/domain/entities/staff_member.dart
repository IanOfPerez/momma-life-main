/// Clinic staff/midwife/provider.
///
/// Mirrors the Firestore `staff/{staffId}` doc.
library;

class StaffMember {
  final String id;
  final String userId;
  final String name;
  final String role;
  final String? email;
  final String? phone;
  final String? specialty;
  final List<String> services;
  final bool active;

  const StaffMember({
    required this.id,
    this.userId = '',
    required this.name,
    this.role = 'Staff',
    this.email,
    this.phone,
    this.specialty,
    this.services = const [],
    this.active = true,
  });

  factory StaffMember.fromMap(String id, Map<String, dynamic> map) =>
      StaffMember(
        id: id,
        userId: map['userId']?.toString() ?? '',
        name: map['name']?.toString() ?? '',
        role: map['role']?.toString() ?? 'Staff',
        email: map['email']?.toString(),
        phone: map['phone']?.toString(),
        specialty: map['specialty']?.toString(),
        services: (map['services'] as List?)?.cast<String>() ?? const [],
        active: map['active'] as bool? ?? true,
      );

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'name': name,
        'role': role,
        'email': email,
        'phone': phone,
        'specialty': specialty,
        'services': services,
        'active': active,
      };
}