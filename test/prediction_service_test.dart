import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mommolife/core/network/prediction_api.dart';
import 'package:mommolife/core/services/prediction_service.dart';
import 'package:mommolife/domain/entities/vital_log.dart';

VitalLog _log({int? age = 28}) => VitalLog(
      id: 'v1',
      age: age,
      bpSystolic: 130,
      bpDiastolic: 88,
      bloodSugar: 95,
      bodyTemp: 98.6,
      heartRate: 80,
      loggedAt: DateTime(2026, 12, 1),
    );

void main() {
  test('maps a High API response without silently falling back to Low',
      () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/predict');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['age'], 28);
      expect(body['heart_rate'], 80);
      return http.Response(
        jsonEncode({
          'risk_level': 'high',
          'risk_label': 'High',
          'predicted_level': 'medium',
          'probability': 0.73,
          'probabilities': {'low': 0.03, 'medium': 0.24, 'high': 0.73},
          'recommended_action': 'Immediate referral',
          'labels': {
            'bloodPressure': 'High',
            'bloodSugar': 'Normal',
            'temperature': 'Normal',
            'heartRate': 'Normal',
          },
          'overridden': true,
          'overrides': {
            'critical': ['bp_systolic'],
            'elevated': <String>[],
          },
          'model': {
            'name': 'mommalife_maternal_risk_mlr',
            'version': '2.0.0',
          },
        }),
        200,
      );
    });

    final service = PredictionService(
      api: PredictionApi(baseUrl: 'https://example.test', client: client),
    );
    final prediction = await service.assess(_log());

    expect(prediction.riskLevel, RiskLevel.high);
    expect(prediction.source, 'api');
    expect(prediction.probabilities['high'], 0.73);
    expect(prediction.modelVersion, '2.0.0');
    expect(prediction.overridden, isTrue);
    expect(prediction.criticalOverrides, ['bp_systolic']);
  });

  test('falls back to rules when the API is not configured', () async {
    final service = PredictionService(api: PredictionApi(baseUrl: ''));
    final prediction = await service.assess(_log());

    expect(prediction.source, 'rules');
    // 130/88 trips the elevated-BP floor, so the local fallback is Moderate.
    expect(prediction.riskLevel, RiskLevel.medium);
  });

  test('falls back to rules when the API returns an error', () async {
    final client = MockClient((_) async => http.Response('down', 503));
    final service = PredictionService(
      api: PredictionApi(baseUrl: 'https://example.test', client: client),
    );
    final prediction = await service.assess(_log());

    expect(prediction.source, 'rules');
    expect(prediction.error, contains('503'));
  });

  test('requires age for the API and falls back otherwise', () async {
    final client = MockClient(
      (_) async => throw StateError('the API must not be called without age'),
    );
    final service = PredictionService(
      api: PredictionApi(baseUrl: 'https://example.test', client: client),
    );
    final prediction = await service.assess(_log(age: null));

    expect(prediction.source, 'rules');
    expect(prediction.error, contains('Age'));
  });

  test('VitalPrediction roundtrip preserves probabilities and source', () {
    final prediction = VitalPrediction(
      riskLevel: RiskLevel.high,
      probabilities: const {'low': 0.03, 'medium': 0.24, 'high': 0.73},
      source: 'api',
      modelVersion: '2.0.0',
      assessedAt: DateTime(2026, 12, 1),
    );

    final copy = VitalPrediction.fromMap(prediction.toMap());

    expect(copy.riskLevel, RiskLevel.high);
    expect(copy.probabilities['high'], 0.73);
    expect(copy.source, 'api');
    expect(copy.modelVersion, '2.0.0');
  });
}
