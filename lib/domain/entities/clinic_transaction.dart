/// Snapshot of a purchased line item at the moment of checkout.
///
/// Line items are denormalized into the transaction document so later edits or
/// deletions of the source `services/{id}` / `packages/{id}` docs never alter
/// recorded history (historical data preservation / snapshotting).
class TransactionItemSnapshot {
  final String serviceId;
  final String name;
  final num price;
  final int quantity;
  final bool isPackage;
  final String? category;

  const TransactionItemSnapshot({
    required this.serviceId,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.isPackage = false,
    this.category,
  });

  num get total => price * quantity;

  factory TransactionItemSnapshot.fromMap(dynamic map) {
    final m = map is Map<String, dynamic> ? map : <String, dynamic>{};
    return TransactionItemSnapshot(
      serviceId: m['serviceId']?.toString() ?? '',
      name: m['name']?.toString() ?? '',
      price: (m['price'] as num?) ?? 0,
      quantity: (m['quantity'] as num?)?.toInt() ?? 1,
      isPackage: m['isPackage'] as bool? ?? false,
      category: m['category']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'serviceId': serviceId,
        'name': name,
        'price': price,
        'quantity': quantity,
        'isPackage': isPackage,
        'category': category,
      };
}

/// A completed clinic transaction (billing/receipt record).
///
/// Mirrors the documented `transaction` schema and lives at
/// `patients/{patientId}/transactions/{id}`. Walk-in patients that are not yet
/// a registered patient are stored under the shared `patients/__walkins__`
/// segment with the typed name snapshotted on the document.
class ClinicTransaction {
  final String id; // Receipt no. (e.g. TXN-<millis>)
  final String patientId;
  final String patientName;
  final List<TransactionItemSnapshot> items;
  final num totalAmount;
  final String paymentMethod;
  final String status; // Paid | Pending | Refunded | Cancelled
  final String? reference; // GCash/OR/transfer reference no.
  final DateTime datetime;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool walkIn;
  final String? pregnancyId;
  final String? appointmentId;
  final String? serviceId;
  final num? amountPaid;
  final num? changeAmount;

  const ClinicTransaction({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.items,
    required this.totalAmount,
    required this.paymentMethod,
    this.status = 'Paid',
    this.reference,
    required this.datetime,
    required this.createdAt,
    this.updatedAt,
    this.walkIn = false,
    this.pregnancyId,
    this.appointmentId,
    this.serviceId,
    this.amountPaid,
    this.changeAmount,
  });

  String get description => items
      .map((i) => i.quantity > 1 ? '${i.name} (x${i.quantity})' : i.name)
      .join(', ');

  ClinicTransaction copyWith({
    String? status,
    DateTime? updatedAt,
  }) =>
      ClinicTransaction(
        id: id,
        patientId: patientId,
        patientName: patientName,
        items: items,
        totalAmount: totalAmount,
        paymentMethod: paymentMethod,
        status: status ?? this.status,
        reference: reference,
        datetime: datetime,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        walkIn: walkIn,
        pregnancyId: pregnancyId,
        appointmentId: appointmentId,
        serviceId: serviceId,
        amountPaid: amountPaid,
        changeAmount: changeAmount,
      );

  factory ClinicTransaction.fromMap(
      String id, String patientId, Map<String, dynamic> m) {
    final items = (m['items'] as List?)
            ?.map((e) => TransactionItemSnapshot.fromMap(e))
            .toList() ??
        const <TransactionItemSnapshot>[];
    return ClinicTransaction(
      id: id,
      patientId: patientId,
      patientName: m['patientName']?.toString() ??
          m['description']?.toString() ??
          '',
      items: items,
      totalAmount: (m['totalAmount'] as num?) ??
          (m['amount'] as num?) ??
          0,
      paymentMethod: m['method']?.toString() ?? m['paymentMethod']?.toString() ?? '',
      status: m['status']?.toString() ?? 'Paid',
      reference: m['reference']?.toString(),
      datetime: _toDateTime(m['datetime']) ?? DateTime.now(),
      createdAt: _toDateTime(m['createdAt']) ?? DateTime.now(),
      updatedAt: _toDateTime(m['updatedAt']),
      walkIn: m['walkIn'] as bool? ?? false,
      pregnancyId: m['pregnancyId']?.toString(),
      appointmentId: m['appointmentId']?.toString(),
      serviceId: m['serviceId']?.toString(),
      amountPaid: m['amountPaid'] as num?,
      changeAmount: m['changeAmount'] as num?,
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'patientName': patientName,
        'items': items.map((i) => i.toMap()).toList(),
        'totalAmount': totalAmount,
        'amount': totalAmount,
        'description': description,
        'paymentMethod': paymentMethod,
        'method': paymentMethod,
        'status': status,
        'reference': reference,
        'datetime': datetime,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'walkIn': walkIn,
        'pregnancyId': pregnancyId,
        'appointmentId': appointmentId,
        'serviceId': serviceId,
        'amountPaid': amountPaid,
        'changeAmount': changeAmount,
      };

  static DateTime? _toDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value == null) return null;
    try {
      return value.toDate() as DateTime;
    } catch (_) {
      return DateTime.tryParse(value.toString());
    }
  }
}