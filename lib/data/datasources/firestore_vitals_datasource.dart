import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:mommolife/core/services/risk_assessment_service.dart';
import 'package:mommolife/domain/entities/mood_entry.dart';
import 'package:mommolife/domain/entities/symptom_entry.dart';
import 'package:mommolife/domain/entities/vital_log.dart';
import 'package:mommolife/domain/repositories/vitals_repository.dart';
import 'package:mommolife/mobile/models/journal_entry.dart';

/// Firestore datasource for `patients/{id}/pregnancies/{pregnancyId}/vitals`
/// (+ symptoms) with an in-memory demo seed so the app renders meaningful data
/// when Firebase isn't linked (widget tests / mock-data mode).
///
/// Pregnancy-scoped records are physically nested under the pregnancy
/// (see `database_structure.md`). When no explicit `pregnancyId` is supplied,
/// the datasource resolves the patient's current pregnancy (`isCurrent`).
/// Falling back to the patient id creates a shadow `pregnancies/{uid}` doc,
/// which hides the real `preg-*` records and makes risk mirroring fail.
class FirestoreVitalsDataSource {
  static const _patients = 'patients';
  static const _pregnancies = 'pregnancies';
  static const _vitals = 'vitals';
  static const _symptoms = 'symptoms';

  FirebaseFirestore? _firestore;
  final Map<String, List<VitalLog>> _memory = {};
  final Map<String, List<SymptomEntry>> _symptomMemory = {};
  final Map<String, List<MoodEntry>> _moodMemory = {};
  List<HighRiskPatient> _riskMemory = const [];
  final _vitalsController = StreamController<List<VitalLog>>.broadcast();
  final _symptomsController = StreamController<List<SymptomEntry>>.broadcast();
  final _moodsController = StreamController<List<MoodEntry>>.broadcast();
  final _riskController =
      StreamController<List<HighRiskPatient>>.broadcast();
  final _riskService = const RiskAssessmentService();

  FirestoreVitalsDataSource() {
    try {
      _firestore = FirebaseFirestore.instance;
    } catch (_) {
      _firestore = null;
    }
    _seedDemo();
  }

  bool get isFirestoreAvailable => _firestore != null;

  /// Resolves the active pregnancy document for [patientId].
  ///
  /// Prefer the patient's `currentPregnancyId` mirror, then fall back to the
  /// `isCurrent == true` query. Returns `null` when the patient has no
  /// pregnancy yet; callers must not invent a pregnancy document.
  Future<String?> _resolvePregnancyId(
      String patientId, String? pregnancyId) async {
    if (pregnancyId != null && pregnancyId.isNotEmpty) return pregnancyId;
    final firestore = _firestore;
    if (firestore == null) return null;

    final patientSnap = await firestore
        .collection(_patients)
        .doc(patientId)
        .get();
    final current = patientSnap.data()?['currentPregnancyId']?.toString();
    if (current != null && current.isNotEmpty) return current;

    final snap = await firestore
        .collection(_patients)
        .doc(patientId)
        .collection(_pregnancies)
        .where('isCurrent', isEqualTo: true)
        .limit(1)
        .get();
    return snap.docs.isEmpty ? null : snap.docs.first.id;
  }

  // ── Vitals ────────────────────────────────────────────────────────────
  Stream<List<VitalLog>> watchVitals(String patientId, [String? pregnancyId]) async* {
    final firestore = _firestore;
    if (firestore != null) {
      final preg = await _resolvePregnancyId(patientId, pregnancyId);
      if (preg == null) {
        yield const <VitalLog>[];
        return;
      }
      yield* firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_pregnancies)
          .doc(preg)
          .collection(_vitals)
          .orderBy('loggedAt', descending: true)
          .limit(50)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => VitalLog.fromMap(d.id, d.data()))
              .toList());
      return;
    }
    yield _memory[patientId] ?? const <VitalLog>[];
    yield* _vitalsController.stream
        .map((_) => _memory[patientId] ?? const <VitalLog>[]);
  }

  Future<void> saveVital(String patientId, VitalLog log,
      [String? pregnancyId]) async {
    final firestore = _firestore;
    if (firestore != null) {
      final preg = await _resolvePregnancyId(patientId, pregnancyId);
      if (preg == null) {
        throw StateError(
            'No active pregnancy found for patient $patientId. Set up the pregnancy before logging vitals.');
      }
      await firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_pregnancies)
          .doc(preg)
          .collection(_vitals)
          .add(log.copyWith(pregnancyId: preg).toMap());
      // Keep the pregnancy's riskLevel in sync for the High-Risk card.
      try {
        await firestore
            .collection(_patients)
            .doc(patientId)
            .collection(_pregnancies)
            .doc(preg)
            .update({'riskLevel': log.riskLevel.name});
      } catch (e) {
        // The reading is already saved; do not turn a mirror failure into a
        // failed save. Surface the problem in debug builds instead of hiding it.
        debugPrint('Could not mirror riskLevel to pregnancy $preg: $e');
      }
      return;
    }
    _memory.putIfAbsent(patientId, () => []).insert(0, log);
    _recomputeRisk();
    _vitalsController.add(_memory[patientId]!);
  }

  // ── Symptoms ──────────────────────────────────────────────────────────
  Stream<List<SymptomEntry>> watchSymptoms(String patientId,
      [String? pregnancyId]) async* {
    final firestore = _firestore;
    if (firestore != null) {
      final preg = await _resolvePregnancyId(patientId, pregnancyId);
      if (preg == null) {
        yield const <SymptomEntry>[];
        return;
      }
      yield* firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_pregnancies)
          .doc(preg)
          .collection(_symptoms)
          .orderBy('loggedAt', descending: true)
          .limit(50)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => SymptomEntry.fromMap(d.id, d.data()))
              .toList());
      return;
    }
    yield _symptomMemory[patientId] ?? const <SymptomEntry>[];
    yield* _symptomsController.stream
        .map((_) => _symptomMemory[patientId] ?? const <SymptomEntry>[]);
  }

  Future<void> saveSymptom(String patientId, SymptomEntry entry,
      [String? pregnancyId]) async {
    final firestore = _firestore;
    if (firestore != null) {
      final preg = await _resolvePregnancyId(patientId, pregnancyId);
      if (preg == null) {
        throw StateError(
            'No active pregnancy found for patient $patientId. Set up the pregnancy before logging symptoms.');
      }
      await firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_pregnancies)
          .doc(preg)
          .collection(_symptoms)
          .add(entry.toMap());
      return;
    }
    _symptomMemory.putIfAbsent(patientId, () => []).insert(0, entry);
    _symptomsController.add(_symptomMemory[patientId]!);
  }

  // ── Moods ──────────────────────────────────────────────────────────────
  Stream<List<MoodEntry>> watchMoods(String patientId,
      [String? pregnancyId]) async* {
    final firestore = _firestore;
    if (firestore != null) {
      final preg = await _resolvePregnancyId(patientId, pregnancyId);
      if (preg == null) {
        yield const <MoodEntry>[];
        return;
      }
      yield* firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_pregnancies)
          .doc(preg)
          .collection('moods')
          .orderBy('loggedAt', descending: true)
          .limit(30)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => MoodEntry.fromMap(d.id, patientId, d.data()))
              .toList());
      return;
    }
    yield _moodMemory[patientId] ?? const <MoodEntry>[];
    yield* _moodsController.stream
        .map((_) => _moodMemory[patientId] ?? const <MoodEntry>[]);
  }

  Future<void> saveMood(String patientId, MoodEntry entry,
      [String? pregnancyId]) async {
    final firestore = _firestore;
    if (firestore != null) {
      final preg = await _resolvePregnancyId(patientId, pregnancyId);
      if (preg == null) {
        throw StateError(
            'No active pregnancy found for patient $patientId. Set up the pregnancy before logging a mood.');
      }
      await firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_pregnancies)
          .doc(preg)
          .collection('moods')
          .add(entry.toMap());
      return;
    }
    _moodMemory.putIfAbsent(patientId, () => []).insert(0, entry);
    _moodsController.add(_moodMemory[patientId]!);
  }

  // ── Journals ──────────────────────────────────────────────────────────
  Stream<List<JournalEntry>> watchJournals(String patientId,
      [String? pregnancyId]) async* {
    final firestore = _firestore;
    if (firestore != null) {
      final preg = await _resolvePregnancyId(patientId, pregnancyId);
      if (preg == null) {
        yield const <JournalEntry>[];
        return;
      }
      yield* firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_pregnancies)
          .doc(preg)
          .collection('journals')
          .orderBy('date', descending: true)
          .limit(50)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => JournalEntry.fromMap(d.id, d.data()))
              .toList());
      return;
    }
    // In-memory fallback — reuse mood memory for mock-data mode.
    final moods = _moodMemory[patientId] ?? const <MoodEntry>[];
    yield moods
        .map((m) => JournalEntry(
              id: m.id,
              date: m.loggedAt,
              mood: m.mood,
              term: '',
              note: m.note ?? '',
            ))
        .toList();
    yield* _moodsController.stream.map((_) {
      final moods = _moodMemory[patientId] ?? const <MoodEntry>[];
      return moods
          .map((m) => JournalEntry(
                id: m.id,
                date: m.loggedAt,
                mood: m.mood,
                term: '',
                note: m.note ?? '',
              ))
          .toList();
    });
  }

  Future<void> saveJournal(String patientId, JournalEntry entry,
      [String? pregnancyId]) async {
    final firestore = _firestore;
    if (firestore != null) {
      final preg = await _resolvePregnancyId(patientId, pregnancyId);
      if (preg == null) {
        throw StateError(
            'No active pregnancy found for patient $patientId. Set up the pregnancy before saving a journal entry.');
      }
      await firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_pregnancies)
          .doc(preg)
          .collection('journals')
          .add(entry.toMap());
      return;
    }
    // In-memory fallback for mock-data mode.
    final moodEntry = MoodEntry(
      id: entry.id,
      patientId: patientId,
      mood: entry.mood,
      note: entry.note.isEmpty ? null : entry.note,
      loggedAt: entry.date,
    );
    _moodMemory.putIfAbsent(patientId, () => []).insert(0, moodEntry);
    _moodsController.add(_moodMemory[patientId]!);
  }

  // ── High-risk patients ──────────────────────────────────────────────
  Stream<List<HighRiskPatient>> watchHighRiskPatients() async* {
    final firestore = _firestore;
    if (firestore != null) {
      // The risk level is mirrored onto the current pregnancy doc on each
      // save. Enrich each row with the patient name and latest reading so the
      // dashboard shows a person, not a UID and a synthetic 0/0 BP.
      yield* firestore
          .collectionGroup(_pregnancies)
          .where('isCurrent', isEqualTo: true)
          .where('riskLevel', whereIn: ['medium', 'high'])
          .limit(20)
          .snapshots()
          .asyncMap((snap) async {
        final result = <HighRiskPatient>[];
        for (final d in snap.docs) {
          final data = d.data();
          final pid = data['patientId']?.toString() ?? 'unknown';
          final risk = riskLevelFrom(data['riskLevel']?.toString());

          final patientSnap =
              await firestore.collection(_patients).doc(pid).get();
          final name = patientSnap.data()?['name']?.toString() ?? pid;

          final vitalSnap = await firestore
              .collection(_patients)
              .doc(pid)
              .collection(_pregnancies)
              .doc(d.id)
              .collection(_vitals)
              .orderBy('loggedAt', descending: true)
              .limit(1)
              .get();
          final latest = vitalSnap.docs.isNotEmpty
              ? VitalLog.fromMap(
                  vitalSnap.docs.first.id, vitalSnap.docs.first.data())
              : VitalLog(
                  id: 'latest',
                  bpSystolic: 0,
                  bpDiastolic: 0,
                  bloodSugar: 0,
                  bodyTemp: 0,
                  loggedAt: DateTime.now(),
                  prediction: VitalPrediction(riskLevel: risk),
                );

          result.add(HighRiskPatient(
            patientId: pid,
            name: name,
            riskLevel: risk,
            latestLog: latest,
          ));
        }
        result.sort((a, b) =>
            _riskWeight(b.riskLevel).compareTo(_riskWeight(a.riskLevel)));
        return result;
      });
      return;
    }
    yield _riskMemory;
    yield* _riskController.stream.map((_) => _riskMemory);
  }

  int _riskWeight(RiskLevel risk) =>
      risk == RiskLevel.high ? 3 : risk == RiskLevel.medium ? 2 : 1;

  void _recomputeRisk() {
    final ranked = <HighRiskPatient>[];
    _memory.forEach((patientId, logs) {
      if (logs.isEmpty) return;
      final latest = logs.first;
      ranked.add(HighRiskPatient(
        patientId: patientId,
        name: _demoPatientNames[patientId] ?? patientId,
        riskLevel: latest.riskLevel,
        latestLog: latest,
      ));
    });
    ranked.sort((a, b) {
      final byRisk = _riskWeight(b.riskLevel).compareTo(_riskWeight(a.riskLevel));
      if (byRisk != 0) return byRisk;
      return b.latestLog.loggedAt.compareTo(a.latestLog.loggedAt);
    });
    _riskMemory = ranked.take(6).toList();
  }

  // ── Demo seed ─────────────────────────────────────────────────────────
  void _seedDemo() {
    // Clinic patients (matches patientsList in patients_screen.dart).
    final names = {
      '1': 'Maria Santos',
      '2': 'Juan Dela Cruz',
      '3': 'Ana Reyes',
      '4': 'Jose Garcia',
      '5': 'Rosa Mendoza',
      '6': 'Pedro Cruz',
      '7': 'Elena Torres',
      '8': 'Miguel Santos',
      '9': 'Sofia Reyes',
      '10': 'David Lim',
      '11': 'Isabella Cruz',
      '12': 'Carlos Mendoza',
    };

    final specs = <String, List<List<Object>>>{
      '1': [
        [1, 142, 92, 205, 99.2, 58.0, 'Anxious'],
        [4, 136, 88, 172, 98.6, 58.4, 'Okay'],
        [9, 120, 80, 110, 98.4, 58.6, 'Happy'],
      ],
      '2': [
        [1, 118, 78, 95, 98.4, 70.0, 'Calm'],
        [6, 122, 80, 102, 98.2, 70.3, 'Okay'],
      ],
      '3': [
        [1, 132, 86, 150, 99.0, 52.0, 'Anxious'],
        [7, 128, 84, 138, 98.7, 52.2, 'Okay'],
        [14, 124, 82, 120, 98.4, 52.4, 'Happy'],
      ],
      '4': [
        [1, 148, 96, 240, 100.6, 74.0, 'Sad'],
        [5, 144, 94, 210, 99.8, 74.2, 'Anxious'],
      ],
      '5': [
        [1, 116, 74, 90, 98.2, 55.0, 'Calm'],
        [8, 118, 76, 95, 98.3, 55.1, 'Okay'],
      ],
      '6': [
        [1, 126, 82, 118, 98.5, 68.0, 'Okay'],
        [4, 120, 78, 108, 98.2, 68.2, 'Happy'],
      ],
      '7': [
        [1, 138, 90, 168, 99.4, 50.0, 'Anxious'],
        [6, 134, 86, 152, 98.9, 50.3, 'Okay'],
        [11, 128, 84, 130, 98.5, 50.5, 'Calm'],
      ],
      '8': [
        [1, 150, 98, 235, 101.0, 72.0, 'Sad'],
        [3, 146, 95, 220, 100.4, 72.1, 'Anxious'],
        [9, 138, 90, 180, 99.2, 72.4, 'Okay'],
      ],
      '9': [
        [1, 121, 79, 100, 98.4, 60.0, 'Happy'],
        [5, 124, 81, 108, 98.6, 60.2, 'Okay'],
      ],
      '10': [
        [1, 130, 85, 140, 99.6, 80.0, 'Okay'],
        [6, 128, 84, 132, 99.0, 80.3, 'Calm'],
      ],
      '11': [
        [1, 118, 76, 92, 98.2, 65.0, 'Happy'],
        [7, 120, 78, 98, 98.4, 65.1, 'Okay'],
        [13, 122, 80, 105, 98.6, 65.2, 'Calm'],
      ],
      '12': [
        [1, 134, 88, 158, 99.2, 69.0, 'Anxious'],
        [5, 130, 86, 145, 98.8, 69.3, 'Okay'],
        [10, 126, 82, 122, 98.5, 69.5, 'Happy'],
      ],
    };

    final now = DateTime.now();
    names.forEach((id, name) {
      final logs = (specs[id] ?? const []).map((row) {
        final daysAgo = row[0] as int;
        return VitalLog(
          id: 'demo-$id-${row[0]}',
          bpSystolic: row[1] as int,
          bpDiastolic: row[2] as int,
          bloodSugar: row[3] as int,
          bodyTemp: row[4] as num,
          weightKg: row[5] as num,
          mood: row[6].toString(),
          loggedAt: now.subtract(Duration(days: daysAgo, hours: 2)),
          loggedFrom: 'mobile',
          prediction: _riskService
              .assess(VitalLog(
                id: 'p',
                bpSystolic: row[1] as int,
                bpDiastolic: row[2] as int,
                bloodSugar: row[3] as int,
                bodyTemp: row[4] as num,
                loggedAt: now,
              )),
        );
      }).toList()..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
      _memory[id] = logs;
      _symptomMemory[id] = [
        SymptomEntry(
          id: 'sym-$id-1',
          symptom: 'Nausea',
          severity: SymptomSeverity.mild,
          note: 'After breakfast',
          loggedAt: now.subtract(const Duration(days: 2, hours: 1)),
        ),
        SymptomEntry(
          id: 'sym-$id-2',
          symptom: 'Fatigue',
          severity: SymptomSeverity.moderate,
          loggedAt: now.subtract(const Duration(days: 5, hours: 3)),
        ),
      ];
    });

    // Mobile demo user (mock-data mode) so the Mother tab has content.
    _memory['demo-user'] = [
      _demoLog(now.subtract(const Duration(days: 1, hours: 2)), 118, 78, 95,
          98.6, 'Calm'),
      _demoLog(now.subtract(const Duration(days: 3, hours: 5)), 120, 80, 112,
          98.4, 'Okay'),
      _demoLog(now.subtract(const Duration(days: 6, hours: 1)), 124, 82, 108,
          98.2, 'Happy'),
    ];
    _symptomMemory['demo-user'] = [
      SymptomEntry(
        id: 'sym-demo-1',
        symptom: 'Mild back strain',
        severity: SymptomSeverity.mild,
        note: 'Felt better after warm compress',
        loggedAt: now.subtract(const Duration(days: 1, hours: 3)),
      ),
    ];

    _recomputeRisk();
  }

  VitalLog _demoLog(DateTime at, int sys, int dia, num bs, num temp,
      String mood) {
    return VitalLog(
      id: 'demo-${at.millisecondsSinceEpoch}',
      bpSystolic: sys,
      bpDiastolic: dia,
      bloodSugar: bs,
      bodyTemp: temp,
      weightKg: 58.5,
      mood: mood,
      loggedAt: at,
      loggedFrom: 'mobile',
      prediction: _riskService.assess(VitalLog(
        id: 'p',
        bpSystolic: sys,
        bpDiastolic: dia,
        bloodSugar: bs,
        bodyTemp: temp,
        loggedAt: at,
      )),
    );
  }

  final Map<String, String> _demoPatientNames = {
    '1': 'Maria Santos',
    '2': 'Juan Dela Cruz',
    '3': 'Ana Reyes',
    '4': 'Jose Garcia',
    '5': 'Rosa Mendoza',
    '6': 'Pedro Cruz',
    '7': 'Elena Torres',
    '8': 'Miguel Santos',
    '9': 'Sofia Reyes',
    '10': 'David Lim',
    '11': 'Isabella Cruz',
    '12': 'Carlos Mendoza',
  };
}