import 'package:mommolife/data/datasources/firestore_vitals_datasource.dart';
import 'package:mommolife/domain/entities/mood_entry.dart';
import 'package:mommolife/domain/entities/symptom_entry.dart';
import 'package:mommolife/domain/entities/vital_log.dart';
import 'package:mommolife/domain/repositories/vitals_repository.dart';
import 'package:mommolife/mobile/models/journal_entry.dart';

class FirestoreVitalsRepository implements VitalsRepository {
  final FirestoreVitalsDataSource _dataSource;

  FirestoreVitalsRepository(this._dataSource);

  @override
  Stream<List<VitalLog>> watchVitals(String patientId, [String? pregnancyId]) =>
      _dataSource.watchVitals(patientId, pregnancyId);

  @override
  Future<void> saveVital(String patientId, VitalLog log,
          [String? pregnancyId]) =>
      _dataSource.saveVital(patientId, log, pregnancyId);

  @override
  Stream<List<SymptomEntry>> watchSymptoms(String patientId,
          [String? pregnancyId]) =>
      _dataSource.watchSymptoms(patientId, pregnancyId);

  @override
  Future<void> saveSymptom(String patientId, SymptomEntry entry,
          [String? pregnancyId]) =>
      _dataSource.saveSymptom(patientId, entry, pregnancyId);

  @override
  Stream<List<MoodEntry>> watchMoods(String patientId,
          [String? pregnancyId]) =>
      _dataSource.watchMoods(patientId, pregnancyId);

  @override
  Future<void> saveMood(String patientId, MoodEntry entry,
          [String? pregnancyId]) =>
      _dataSource.saveMood(patientId, entry, pregnancyId);

  @override
  Stream<List<JournalEntry>> watchJournals(String patientId) =>
      _dataSource.watchJournals(patientId);

  @override
  Future<void> saveJournal(String patientId, JournalEntry entry) =>
      _dataSource.saveJournal(patientId, entry);

  @override
  Stream<List<HighRiskPatient>> watchHighRiskPatients() =>
      _dataSource.watchHighRiskPatients();
}