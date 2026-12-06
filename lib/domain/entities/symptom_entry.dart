/// A patient-reported symptom (mobile symptom log).
///
/// Mirrors `patients/{patientId}/pregnancies/{pregnancyId}/symptoms/{id}`.
library;

enum SymptomSeverity { mild, moderate, severe }

class SymptomEntry {
  final String id;
  final String? patientId;
  final String? pregnancyId;
  final String symptom;
  final SymptomSeverity severity;
  final String? note;
  final DateTime loggedAt;

  const SymptomEntry({
    required this.id,
    this.patientId,
    this.pregnancyId,
    required this.symptom,
    this.severity = SymptomSeverity.mild,
    this.note,
    required this.loggedAt,
  });

  factory SymptomEntry.fromMap(String id, Map<String, dynamic> map) {
    return SymptomEntry(
      id: id,
      patientId: map['patientId']?.toString(),
      pregnancyId: map['pregnancyId']?.toString(),
      symptom: map['symptom']?.toString() ?? '',
      severity: severityFrom(map['severity']?.toString()),
      note: map['note']?.toString(),
      loggedAt: _toDateTime(map['loggedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'pregnancyId': pregnancyId,
        'symptom': symptom,
        'severity': severity.name,
        'note': note,
        'loggedAt': loggedAt,
      };
}

SymptomSeverity severityFrom(String? value) {
  for (final severity in SymptomSeverity.values) {
    if (severity.name == value) return severity;
  }
  return SymptomSeverity.mild;
}

DateTime _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return DateTime.now();
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return DateTime.now();
  }
}