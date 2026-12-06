import 'package:mommolife/core/network/prediction_api.dart';
import 'package:mommolife/core/services/risk_assessment_service.dart';
import 'package:mommolife/domain/entities/vital_log.dart';

/// Calls the FastAPI maternal-risk service and maps its snake_case response
/// onto [VitalPrediction].
///
/// The local [RiskAssessmentService] is still the fallback: if the API URL is
/// not configured, the reading has no age, or the service is unreachable, the
/// app saves the reading with a clearly marked rule-based estimate instead of
/// losing the log. Never store the raw API payload: its keys do not match the
/// Firestore `prediction` schema and a missing `riskLevel` would silently read
/// back as Low.
class PredictionService {
  final PredictionApi api;
  final RiskAssessmentService fallback;

  PredictionService({
    required this.api,
    this.fallback = const RiskAssessmentService(),
  });

  Future<VitalPrediction> assess(VitalLog log) async {
    final local = fallback.assess(log);

    if (!api.isConfigured) {
      return local.copyWith(source: 'rules');
    }
    if (log.age == null) {
      return local.copyWith(
        source: 'rules',
        error: 'Age is required for the prediction service.',
      );
    }

    try {
      final json = await api.predict(
        age: log.age!,
        bpSystolic: log.bpSystolic,
        bpDiastolic: log.bpDiastolic,
        bloodSugarMgdl: log.bloodSugar,
        bodyTemp: log.bodyTemp,
        heartRate: log.heartRate,
        weightKg: log.weightKg,
      );
      return _fromApi(json);
    } catch (e) {
      return local.copyWith(source: 'rules', error: e.toString());
    }
  }

  VitalPrediction _fromApi(Map<String, dynamic> json) {
    final level = riskLevelFromApi(json['risk_level']?.toString()) ??
        riskLevelFromApi(json['risk_label']?.toString());
    if (level == null) {
      throw const PredictionApiException(
          'The prediction response did not contain a recognised risk level.');
    }

    final probabilities = (json['probabilities'] as Map?)
            ?.map((k, v) =>
                MapEntry(k.toString(), (v as num?)?.toDouble() ?? 0)) ??
        const <String, double>{};
    final labels = (json['labels'] as Map?)
            ?.map((k, v) => MapEntry(k.toString(), v.toString())) ??
        const <String, String>{};
    final overrides = json['overrides'] as Map?;
    final model = json['model'] as Map?;

    final critical = (overrides?['critical'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];
    final elevated = (overrides?['elevated'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];

    final probability = (json['probability'] as num?)?.toDouble() ??
        probabilities.values.fold<double>(0, (max, p) => p > max ? p : max);

    return VitalPrediction(
      riskLevel: level,
      labels: labels,
      recommendedAction: json['recommended_action']?.toString() ?? '',
      confidence: probability,
      probabilities: probabilities,
      predictedLevel: json['predicted_level']?.toString(),
      overridden: json['overridden'] as bool? ?? false,
      criticalOverrides: critical,
      elevatedOverrides: elevated,
      modelVersion: model?['version']?.toString() ?? '',
      source: 'api',
      assessedAt: DateTime.now(),
    );
  }
}
