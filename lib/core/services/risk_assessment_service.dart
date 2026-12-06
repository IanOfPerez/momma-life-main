import 'dart:math' as math;

import 'package:mommolife/domain/entities/vital_log.dart';

/// Rule-based vitals prediction engine.
///
/// Scores each reading and produces a [VitalPrediction] (risk level + per
/// metric labels + an actionable recommendation). The same thresholds drive
/// the mobile risk banner, the admin Health Logs predictions, and the
/// High-Risk Patients dashboard card. A future Cloud Function
/// (`predictVitalsRisk`) can replicate this logic server-side.
class RiskAssessmentService {
  const RiskAssessmentService();

  VitalPrediction assess(VitalLog log) {
    final labels = <String, String>{};
    var score = 0;

    // Blood pressure (pregnancy thresholds).
    if (log.bpSystolic >= 140 || log.bpDiastolic >= 90) {
      labels['bloodPressure'] = 'High';
      score = math.max(score, 2);
    } else if (log.bpSystolic >= 130 || log.bpDiastolic >= 85) {
      labels['bloodPressure'] = 'Elevated';
      score = math.max(score, 1);
    } else {
      labels['bloodPressure'] = 'Normal';
    }

    // Blood sugar (mg/dL).
    if (log.bloodSugar >= 180) {
      labels['bloodSugar'] = 'High';
      score = math.max(score, 2);
    } else if (log.bloodSugar >= 126) {
      labels['bloodSugar'] = 'Elevated';
      score = math.max(score, 1);
    } else {
      labels['bloodSugar'] = 'Normal';
    }

    // Body temperature (°F).
    if (log.bodyTemp >= 100.4) {
      labels['temperature'] = 'Febrile';
      score = math.max(score, 2);
    } else if (log.bodyTemp >= 99.5) {
      labels['temperature'] = 'Elevated';
      score = math.max(score, 1);
    } else {
      labels['temperature'] = 'Normal';
    }

    final risk = RiskLevel.values[score];
    final action = switch (risk) {
      RiskLevel.high =>
        'Seek medical attention promptly. Share this log with your care team.',
      RiskLevel.medium => 'Monitor closely and re-check your vitals soon.',
      RiskLevel.low => 'All indicators look healthy. Keep logging regularly!',
    };

    // The local rules do not produce calibrated probabilities; leave the
    // confidence at zero instead of presenting a fabricated number.
    return VitalPrediction(
      riskLevel: risk,
      labels: labels,
      recommendedAction: action,
    );
  }

  static String riskLabel(RiskLevel level) =>
      switch (level) { RiskLevel.low => 'Low', RiskLevel.medium => 'Medium', RiskLevel.high => 'High' };
}