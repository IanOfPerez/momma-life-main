import 'dart:convert';

import 'package:http/http.dart' as http;

class PredictionApiException implements Exception {
  final String message;
  const PredictionApiException(this.message);

  @override
  String toString() => 'PredictionApiException: $message';
}

/// Thin HTTP client for the MommaLife vitals service.
///
/// The base URL is supplied at build time, for example:
/// `flutter run -d chrome --dart-define=RISK_API_BASE_URL=https://...`.
/// When it is empty the app keeps working with the local rule fallback.
class PredictionApi {
  final String baseUrl;
  final http.Client _client;

  PredictionApi({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  bool get isConfigured => baseUrl.trim().isNotEmpty;

  Future<Map<String, dynamic>> predict({
    required int age,
    required int bpSystolic,
    required int bpDiastolic,
    required num bloodSugarMgdl,
    required num bodyTemp,
    int? heartRate,
    num? weightKg,
  }) async {
    if (!isConfigured) {
      throw const PredictionApiException('No prediction API URL configured.');
    }

    final uri = Uri.parse(
        '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/predict');
    final payload = <String, dynamic>{
      'age': age,
      'bp_systolic': bpSystolic,
      'bp_diastolic': bpDiastolic,
      'blood_sugar_mgdl': bloodSugarMgdl,
      'body_temp': bodyTemp,
      'temperature_unit': 'F',
      'heart_rate': ?heartRate,
      'weight_kg': ?weightKg,
    };

    final response = await _client
        .post(
          uri,
          headers: const {'content-type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw PredictionApiException(
          'Prediction API returned ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const PredictionApiException(
          'Prediction API returned an unexpected response shape.');
    }
    return decoded;
  }

  void dispose() => _client.close();
}
