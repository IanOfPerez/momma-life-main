/// A chartable health metric series (weight/BP/etc.) used by the mobile
/// dashboard and admin Health Logs. Complements `VitalLog` for trend charts.
///
/// Mirrors `patients/{patientId}/health_metrics/{metricId}`.
library;

enum HealthMetricType { weight, bloodPressureSystolic, bloodPressureDiastolic, bloodSugar }

class HealthMetricEntry {
  final String id;
  final String patientId;
  final HealthMetricType type;
  final num value;
  final DateTime loggedAt;

  const HealthMetricEntry({
    required this.id,
    required this.patientId,
    required this.type,
    required this.value,
    required this.loggedAt,
  });

  factory HealthMetricEntry.fromMap(String id, String patientId,
      Map<String, dynamic> map) {
    return HealthMetricEntry(
      id: id,
      patientId: patientId,
      type: metricTypeFrom(map['type']?.toString()),
      value: (map['value'] as num?) ?? 0,
      loggedAt: _toDateTime(map['loggedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'type': type.name,
        'value': value,
        'loggedAt': loggedAt,
      };
}

HealthMetricType metricTypeFrom(String? value) {
  for (final type in HealthMetricType.values) {
    if (type.name == value) return type;
  }
  return HealthMetricType.weight;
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