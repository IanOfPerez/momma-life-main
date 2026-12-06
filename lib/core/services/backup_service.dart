import 'package:cloud_firestore/cloud_firestore.dart';

/// Builds a downloadable JSON snapshot of the clinic's clinical and
/// operational records.
///
/// The backup is intentionally read-only and runs with the signed-in staff
/// account, so Firestore rules stay in force. Chat threads and credentials
/// are not included.
class BackupService {
  Future<Map<String, dynamic>> createBackup() async {
    final db = FirebaseFirestore.instance;
    final backup = <String, dynamic>{
      'generatedAt': DateTime.now().toIso8601String(),
      'projectId': 'mommalife-a90aa',
      'data': <String, dynamic>{},
    };
    final data = backup['data'] as Map<String, dynamic>;

    Future<List<Map<String, dynamic>>> readCollection(String name) async {
      final snap = await db.collection(name).get();
      return snap.docs
          .map((d) => <String, dynamic>{'id': d.id, ...d.data()})
          .toList();
    }

    Future<List<Map<String, dynamic>>> readGroup(String name) async {
      final snap = await db.collectionGroup(name).get();
      return snap.docs
          .map((d) => <String, dynamic>{
                'id': d.id,
                'path': d.reference.path,
                ...d.data(),
              })
          .toList();
    }

    final patients = await readCollection('patients');
    for (final patient in patients) {
      final patientId = patient['id'] as String;
      final pregnanciesSnap = await db
          .collection('patients')
          .doc(patientId)
          .collection('pregnancies')
          .get();
      final pregnancies = <Map<String, dynamic>>[];
      for (final pregnancy in pregnanciesSnap.docs) {
        final record = <String, dynamic>{
          'id': pregnancy.id,
          ...pregnancy.data(),
        };
        for (final sub in ['vitals', 'symptoms', 'moods', 'journals']) {
          final subSnap = await pregnancy.reference.collection(sub).get();
          record[sub] = subSnap.docs
              .map((d) => <String, dynamic>{'id': d.id, ...d.data()})
              .toList();
        }
        pregnancies.add(record);
      }
      patient['pregnancies'] = pregnancies;
    }
    data['patients'] = patients;
    data['appointments'] = await readGroup('appointments');
    data['transactions'] = await readGroup('transactions');

    for (final collection in [
      'articles',
      'article_categories',
      'services',
      'packages',
      'events',
      'staff',
      'users',
    ]) {
      data[collection] = await readCollection(collection);
    }

    return backup;
  }
}
