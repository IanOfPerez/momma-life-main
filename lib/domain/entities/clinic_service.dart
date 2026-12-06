/// A bookable clinic service (e.g. Prenatal Checkup, Ultrasound).
///
/// Mirrors the Firestore `services/{serviceId}` doc.
library;

class ClinicService {
  final String id;
  final String name;
  final String? description;

  /// Non-PhilHealth / standard cash price.
  final num price;

  /// PhilHealth rate. `null` means the service has no PhilHealth coverage.
  final num? philhealthPrice;
  final String? category;
  final bool active;
  /// Controls POS catalog visibility:
  /// - `'standalone'` (default): sold individually
  /// - `'package-only'`: only sold as part of a package, hidden from POS
  /// - `'both'`: sold individually AND available in packages
  final String visibility;

  const ClinicService({
    required this.id,
    required this.name,
    this.description,
    this.price = 0,
    this.philhealthPrice,
    this.category,
    this.active = true,
    this.visibility = 'standalone',
  });

  factory ClinicService.fromMap(String id, Map<String, dynamic> map) =>
      ClinicService(
        id: id,
        name: map['name']?.toString() ?? '',
        description: map['description']?.toString(),
        price: (map['price'] as num?) ?? 0,
        philhealthPrice: map['philhealthPrice'] as num?,
        category: map['category']?.toString(),
        active: map['active'] as bool? ?? true,
        visibility: map['visibility']?.toString() ?? 'standalone',
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'price': price,
        'philhealthPrice': philhealthPrice,
        'category': category,
        'active': active,
        'visibility': visibility,
      };
}