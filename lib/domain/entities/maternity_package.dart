/// A bundled maternity care package (multiple services).
///
/// Mirrors the Firestore `packages/{packageId}` doc.
library;

class MaternityPackage {
  final String id;
  final String name;
  final String? description;
  final num price;
  final List<String> serviceIds;
  final bool active;

  const MaternityPackage({
    required this.id,
    required this.name,
    this.description,
    this.price = 0,
    this.serviceIds = const [],
    this.active = true,
  });

  factory MaternityPackage.fromMap(String id, Map<String, dynamic> map) =>
      MaternityPackage(
        id: id,
        name: map['name']?.toString() ?? '',
        description: map['description']?.toString(),
        price: (map['price'] as num?) ?? 0,
        serviceIds: (map['serviceIds'] as List?)?.cast<String>() ?? const [],
        active: map['active'] as bool? ?? true,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'price': price,
        'serviceIds': serviceIds,
        'active': active,
      };
}