import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mommolife/domain/entities/clinic_transaction.dart';

/// Firestore datasource for clinic transactions stored at
/// `patients/{patientId}/transactions/{id}`, with an in-memory demo seed
/// (mock-data mode) matching the existing admin rows.
///
/// Walk-in receipts (no registered patient) live under the shared
/// `patients/__walkins__` segment with the typed patient name snapshot on the
/// document. Transaction line items are snapshotted at checkout so later edits
/// to services/packages never alter recorded history.
class FirestoreTransactionsDataSource {
  static const _patients = 'patients';
  static const _transactions = 'transactions';
  static const walkInPatientId = '__walkins__';

  FirebaseFirestore? _firestore;
  final List<ClinicTransaction> _memory = [];
  final _controller = StreamController<List<ClinicTransaction>>.broadcast();

  FirestoreTransactionsDataSource() {
    try {
      _firestore = FirebaseFirestore.instance;
    } catch (_) {
      _firestore = null;
    }
    _seedDemo();
  }

  bool get isFirestoreAvailable => _firestore != null;

  ClinicTransaction _transactionFromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data());
    final parts = doc.reference.path.split('/');
    var patientId = data['patientId']?.toString() ?? '';
    if (parts.length >= 4 &&
        parts[0] == _patients &&
        patientId.isEmpty) {
      patientId = parts[1];
    }
    return ClinicTransaction.fromMap(doc.id, patientId, data);
  }

  Stream<List<ClinicTransaction>> watchAllTransactions() async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collectionGroup(_transactions)
          .snapshots()
          .handleError((error) {})
          .map((snap) {
        final list = <ClinicTransaction>[];
        for (final doc in snap.docs) {
          try {
            list.add(_transactionFromDoc(doc));
          } catch (_) {}
        }
        list.sort((a, b) => b.datetime.compareTo(a.datetime));
        return list;
      });
      return;
    }
    yield List.of(_memory);
    yield* _controller.stream.map((_) => _memory);
  }

  Stream<List<ClinicTransaction>> watchPatientTransactions(
      String patientId) async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_transactions)
          .orderBy('datetime', descending: true)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) =>
                  ClinicTransaction.fromMap(d.id, patientId, d.data()))
              .toList());
      return;
    }
    final list = _memory
        .where((t) => t.patientId == patientId)
        .toList();
    yield list;
    yield* _controller.stream
        .map((_) => _memory.where((t) => t.patientId == patientId).toList());
  }

  Future<void> saveTransaction(ClinicTransaction transaction) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_patients)
          .doc(transaction.patientId)
          .collection(_transactions)
          .doc(transaction.id)
          .set(transaction.toMap());
      return;
    }
    final index = _memory.indexWhere((t) => t.id == transaction.id);
    if (index >= 0) {
      _memory[index] = transaction;
    } else {
      _memory.insert(0, transaction);
    }
    _controller.add(_memory);
  }

  Future<void> updateTransactionStatus({
    required String id,
    required String patientId,
    required String status,
  }) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_transactions)
          .doc(id)
          .update({'status': status, 'updatedAt': DateTime.now()});
      return;
    }
    final index = _memory.indexWhere((t) => t.id == id);
    if (index >= 0) {
      _memory[index] = _memory[index]
          .copyWith(status: status, updatedAt: DateTime.now());
    }
    _controller.add(_memory);
  }

  Future<void> deleteTransaction({
    required String id,
    required String patientId,
  }) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_transactions)
          .doc(id)
          .delete();
      return;
    }
    _memory.removeWhere((t) => t.id == id);
    _controller.add(_memory);
  }

  void _seedDemo() {
    final now = DateTime.now();
    ClinicTransaction t(
      String id,
      String patientId,
      String patientName,
      List<TransactionItemSnapshot> items,
      num total,
      String method,
      String status,
      DateTime datetime,
    ) =>
        ClinicTransaction(
          id: id,
          patientId: patientId,
          patientName: patientName,
          items: items,
          totalAmount: total,
          paymentMethod: method,
          status: status,
          reference: 'GCash-$id',
          datetime: datetime,
          createdAt: datetime,
        );

    _memory
      ..add(t(
        'TXN-1001',
        '1',
        'Maria Santos',
        const [
          TransactionItemSnapshot(
              serviceId: 's1', name: 'Pre-Natal Services', price: 150),
        ],
        150,
        'Cash',
        'Paid',
        now.subtract(const Duration(hours: 2)),
      ))
      ..add(t(
        'TXN-1002',
        walkInPatientId,
        'Walk-in Patient',
        const [
          TransactionItemSnapshot(
              serviceId: 'p1',
              name: 'Maternal Care Package (MCP)',
              price: 8000,
              isPackage: true),
        ],
        8000,
        'GCash',
        'Paid',
        now.subtract(const Duration(days: 1)),
      ));

    _controller.add(_memory);
  }
}