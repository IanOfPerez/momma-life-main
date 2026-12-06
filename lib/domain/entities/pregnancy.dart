/// A pregnancy episode (repeat-patient model).
///
/// Mirrors the Firestore `patients/{patientId}/pregnancies/{pregnancyId}` doc.
/// A patient has 1:N pregnancies; `patients/{id}.currentPregnancyId` points at
/// the active one. All pregnancy-scoped records (vitals, appointments,
/// transactions, journals, symptoms) physically nest underneath this doc.
library;

enum PregnancyStatus { active, delivered, miscarried, archived }

enum DeliveryMode { vaginal, cSection, unknown }

class Pregnancy {
  final String id;
  final String patientId;
  final int number;
  final DateTime? startDate;
  final DateTime? edd;
  final DateTime? dateOfBirth;
  final DeliveryMode? deliveryMode;
  final String? assignedMidwifeId;
  final String? assignedDoctorId;
  final String? riskLevel; // low | medium | high (per-pregnancy)
  final bool isCurrent;
  final PregnancyStatus status;

  const Pregnancy({
    required this.id,
    required this.patientId,
    this.number = 1,
    this.startDate,
    this.edd,
    this.dateOfBirth,
    this.deliveryMode,
    this.assignedMidwifeId,
    this.assignedDoctorId,
    this.riskLevel,
    this.isCurrent = true,
    this.status = PregnancyStatus.active,
  });

  Pregnancy copyWith({
    String? id,
    String? patientId,
    DateTime? startDate,
    DateTime? edd,
    bool? isCurrent,
    PregnancyStatus? status,
    String? riskLevel,
    String? assignedMidwifeId,
    String? assignedDoctorId,
  }) =>
      Pregnancy(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        number: number,
        startDate: startDate ?? this.startDate,
        edd: edd ?? this.edd,
        dateOfBirth: dateOfBirth,
        deliveryMode: deliveryMode,
        assignedMidwifeId: assignedMidwifeId ?? this.assignedMidwifeId,
        assignedDoctorId: assignedDoctorId ?? this.assignedDoctorId,
        riskLevel: riskLevel ?? this.riskLevel,
        isCurrent: isCurrent ?? this.isCurrent,
        status: status ?? this.status,
      );

  factory Pregnancy.fromMap(String id, Map<String, dynamic> map) {
    return Pregnancy(
      id: id,
      patientId: map['patientId']?.toString() ?? id,
      number: (map['number'] as num?)?.toInt() ?? 1,
      startDate: _toDateTime(map['startDate']),
      edd: _toDateTime(map['edd']) ?? _toDateTime(map['dueDate']),
      dateOfBirth: _toDateTime(map['dateOfBirth']),
      deliveryMode: _deliveryModeFrom(map['deliveryMode']?.toString()),
      assignedMidwifeId: map['assignedMidwifeId']?.toString(),
      assignedDoctorId: map['assignedDoctorId']?.toString(),
      riskLevel: map['riskLevel']?.toString(),
      isCurrent: map['isCurrent'] as bool? ?? true,
      status: _statusFrom(map['status']?.toString()),
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'number': number,
        'startDate': startDate,
        'edd': edd,
        'dueDate': edd,
        'dateOfBirth': dateOfBirth,
        'deliveryMode': deliveryMode?.name,
        'assignedMidwifeId': assignedMidwifeId,
        'assignedDoctorId': assignedDoctorId,
        'riskLevel': riskLevel,
        'isCurrent': isCurrent,
        'status': status.name,
      };

  static PregnancyStatus _statusFrom(String? value) {
    for (final s in PregnancyStatus.values) {
      if (s.name == value) return s;
    }
    return PregnancyStatus.active;
  }

  static DeliveryMode? _deliveryModeFrom(String? value) {
    for (final m in DeliveryMode.values) {
      if (m.name == value) return m;
    }
    return null;
  }
}

DateTime? _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return null;
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return DateTime.tryParse(value.toString());
  }
}