import 'package:mommolife/domain/entities/mood_entry.dart';
import 'package:mommolife/domain/entities/symptom_entry.dart';
import 'package:mommolife/domain/entities/vital_log.dart';
import 'package:mommolife/mobile/models/journal_entry.dart';

abstract interface class VitalsRepository {
  /// `pregnancyId` optional; defaults to the current pregnancy.
  Stream<List<VitalLog>> watchVitals(String patientId, [String? pregnancyId]);

  Future<void> saveVital(String patientId, VitalLog log,
      [String? pregnancyId]);

  Stream<List<SymptomEntry>> watchSymptoms(String patientId,
      [String? pregnancyId]);

  Future<void> saveSymptom(String patientId, SymptomEntry entry,
      [String? pregnancyId]);

  Stream<List<MoodEntry>> watchMoods(String patientId, [String? pregnancyId]);

  Future<void> saveMood(String patientId, MoodEntry entry,
      [String? pregnancyId]);

  Stream<List<JournalEntry>> watchJournals(String patientId);

  Future<void> saveJournal(String patientId, JournalEntry entry);

  /// Latest computed risk per patient, used by the admin High-Risk card.
  Stream<List<HighRiskPatient>> watchHighRiskPatients();
}

class HighRiskPatient {
  final String patientId;
  final String name;
  final RiskLevel riskLevel;
  final VitalLog latestLog;

  const HighRiskPatient({
    required this.patientId,
    required this.name,
    required this.riskLevel,
    required this.latestLog,
  });
}