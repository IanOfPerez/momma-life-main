/// Health log captured from the mobile vitals form (or a staff entry).
///
/// Mirrors the Firestore schema
/// `patients/{patientId}/pregnancies/{pregnancyId}/vitals/{vitalId}`
/// (see `database_structure.md`). The computed `prediction` field
/// powers the mobile risk banner and the admin Health Logs / High-Risk view.
library;

enum RiskLevel { low, medium, high }

/// Predicted result derived from a single [VitalLog].
///
/// `source` is `'api'` when the FastAPI model answered and `'rules'` when the
/// local fallback was used. The probabilities and model version are persisted
/// so the prediction can be reviewed later without re-calling the service.
class VitalPrediction {
  final RiskLevel riskLevel;
  final Map<String, String> labels;
  final String recommendedAction;
  final double confidence;
  final Map<String, double> probabilities;
  final String? predictedLevel;
  final bool overridden;
  final List<String> criticalOverrides;
  final List<String> elevatedOverrides;
  final String modelVersion;
  final String source;
  final String? error;
  final DateTime? assessedAt;

  const VitalPrediction({
    required this.riskLevel,
    this.labels = const {},
    this.recommendedAction = '',
    this.confidence = 0,
    this.probabilities = const {},
    this.predictedLevel,
    this.overridden = false,
    this.criticalOverrides = const [],
    this.elevatedOverrides = const [],
    this.modelVersion = '',
    this.source = 'rules',
    this.error,
    this.assessedAt,
  });

  factory VitalPrediction.fromMap(Map<String, dynamic> map) {
    final labels = (map['labels'] as Map?)
            ?.map((k, v) => MapEntry(k.toString(), v.toString())) ??
        const <String, String>{};
    final probabilities = (map['probabilities'] as Map?)
            ?.map((k, v) =>
                MapEntry(k.toString(), (v as num?)?.toDouble() ?? 0)) ??
        const <String, double>{};
    final critical = (map['criticalOverrides'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];
    final elevated = (map['elevatedOverrides'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];

    return VitalPrediction(
      riskLevel: riskLevelFrom(map['riskLevel']?.toString()),
      labels: labels,
      recommendedAction: map['recommendedAction']?.toString() ?? '',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0,
      probabilities: probabilities,
      predictedLevel: map['predictedLevel']?.toString(),
      overridden: map['overridden'] as bool? ?? false,
      criticalOverrides: critical,
      elevatedOverrides: elevated,
      modelVersion: map['modelVersion']?.toString() ?? '',
      source: map['source']?.toString() ?? 'rules',
      error: map['error']?.toString(),
      assessedAt: _toNullableDateTime(map['assessedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'riskLevel': riskLevel.name,
        'labels': labels,
        'recommendedAction': recommendedAction,
        'confidence': confidence,
        'probabilities': probabilities,
        'predictedLevel': predictedLevel,
        'overridden': overridden,
        'criticalOverrides': criticalOverrides,
        'elevatedOverrides': elevatedOverrides,
        'modelVersion': modelVersion,
        'source': source,
        'error': error,
        'assessedAt': assessedAt,
      };

  VitalPrediction copyWith({
    RiskLevel? riskLevel,
    Map<String, String>? labels,
    String? recommendedAction,
    double? confidence,
    Map<String, double>? probabilities,
    String? predictedLevel,
    bool? overridden,
    List<String>? criticalOverrides,
    List<String>? elevatedOverrides,
    String? modelVersion,
    String? source,
    String? error,
    DateTime? assessedAt,
  }) =>
      VitalPrediction(
        riskLevel: riskLevel ?? this.riskLevel,
        labels: labels ?? this.labels,
        recommendedAction: recommendedAction ?? this.recommendedAction,
        confidence: confidence ?? this.confidence,
        probabilities: probabilities ?? this.probabilities,
        predictedLevel: predictedLevel ?? this.predictedLevel,
        overridden: overridden ?? this.overridden,
        criticalOverrides: criticalOverrides ?? this.criticalOverrides,
        elevatedOverrides: elevatedOverrides ?? this.elevatedOverrides,
        modelVersion: modelVersion ?? this.modelVersion,
        source: source ?? this.source,
        error: error ?? this.error,
        assessedAt: assessedAt ?? this.assessedAt,
      );
}

class VitalLog {
  final String id;
  final String? patientId;
  final String? pregnancyId;
  /// Maternal age at the time of the reading. Required by the prediction API;
  /// stored with the log so the model input can be reproduced later.
  final int? age;
  final int bpSystolic;
  final int bpDiastolic;
  final num bloodSugar;
  final num bodyTemp;
  final int? heartRate;
  final int? spo2;
  final int? respiratoryRate;
  final num? weightKg;
  final String mood;
  final String? notes;
  final DateTime loggedAt;
  final String loggedFrom;
  final VitalPrediction prediction;

  const VitalLog({
    required this.id,
    this.patientId,
    this.pregnancyId,
    this.age,
    required this.bpSystolic,
    required this.bpDiastolic,
    required this.bloodSugar,
    required this.bodyTemp,
    this.heartRate,
    this.spo2,
    this.respiratoryRate,
    this.weightKg,
    this.mood = 'Okay',
    this.notes,
    required this.loggedAt,
    this.loggedFrom = 'mobile',
    this.prediction = const VitalPrediction(riskLevel: RiskLevel.low),
  });

  RiskLevel get riskLevel => prediction.riskLevel;

  VitalLog copyWith({
    String? id,
    VitalPrediction? prediction,
    String? pregnancyId,
    int? age,
  }) =>
      VitalLog(
        id: id ?? this.id,
        patientId: patientId,
        pregnancyId: pregnancyId ?? this.pregnancyId,
        age: age ?? this.age,
        bpSystolic: bpSystolic,
        bpDiastolic: bpDiastolic,
        bloodSugar: bloodSugar,
        bodyTemp: bodyTemp,
        heartRate: heartRate,
        spo2: spo2,
        respiratoryRate: respiratoryRate,
        weightKg: weightKg,
        mood: mood,
        notes: notes,
        loggedAt: loggedAt,
        loggedFrom: loggedFrom,
        prediction: prediction ?? this.prediction,
      );

  String get summary {
    final bp = '$bpSystolic/$bpDiastolic';
    final bs = '$bloodSugar';
    final temp = '$bodyTemp';
    final time = _timeOf(loggedAt);
    return 'BP: $bp, BS: $bs mg/dL, $temp°F, $time';
  }

  factory VitalLog.fromMap(String id, Map<String, dynamic> map) {
    return VitalLog(
      id: id,
      patientId: map['patientId']?.toString(),
      pregnancyId: map['pregnancyId']?.toString(),
      age: (map['age'] as num?)?.toInt(),
      bpSystolic: (map['bpSystolic'] as num?)?.toInt() ?? 0,
      bpDiastolic: (map['bpDiastolic'] as num?)?.toInt() ?? 0,
      bloodSugar: (map['bloodSugar'] as num?) ?? 0,
      bodyTemp: (map['bodyTemp'] as num?) ?? 0,
      heartRate: (map['heartRate'] as num?)?.toInt(),
      spo2: (map['spo2'] as num?)?.toInt(),
      respiratoryRate: (map['respiratoryRate'] as num?)?.toInt(),
      weightKg: map['weightKg'] as num?,
      mood: map['mood']?.toString() ?? 'Okay',
      notes: map['notes']?.toString(),
      loggedAt: _toDateTime(map['loggedAt']),
      loggedFrom: map['loggedFrom']?.toString() ?? 'mobile',
      prediction: map['prediction'] is Map<String, dynamic>
          ? VitalPrediction.fromMap(map['prediction'] as Map<String, dynamic>)
          : VitalPrediction.fromMap(map),
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'pregnancyId': pregnancyId,
        'age': age,
        'bpSystolic': bpSystolic,
        'bpDiastolic': bpDiastolic,
        'bloodSugar': bloodSugar,
        'bodyTemp': bodyTemp,
        'heartRate': heartRate,
        'spo2': spo2,
        'respiratoryRate': respiratoryRate,
        'weightKg': weightKg,
        'mood': mood,
        'notes': notes,
        'loggedAt': loggedAt,
        'loggedFrom': loggedFrom,
        'prediction': prediction.toMap(),
      };
}

RiskLevel riskLevelFrom(String? value) {
  final apiLevel = riskLevelFromApi(value);
  if (apiLevel != null) return apiLevel;
  for (final level in RiskLevel.values) {
    if (level.name == value) return level;
  }
  return RiskLevel.low;
}

/// Maps the prediction API's class names (`low`, `medium`/`moderate`, `high`)
/// and the app's enum names to a [RiskLevel]. Returns `null` for an unknown
/// value so callers can fall back instead of silently treating it as Low.
RiskLevel? riskLevelFromApi(String? value) {
  switch (value?.toLowerCase()) {
    case 'low':
      return RiskLevel.low;
    case 'medium':
    case 'moderate':
    case 'mid':
      return RiskLevel.medium;
    case 'high':
      return RiskLevel.high;
    default:
      return null;
  }
}

DateTime? _toNullableDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return null;
  }
}

/// Handles both Firestore `Timestamp` docs and in-memory `DateTime` demo data.
DateTime _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return DateTime.now();
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return DateTime.now();
  }
}

String _timeOf(DateTime dt) {
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final meridiem = dt.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $meridiem';
}