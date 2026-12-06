import 'package:mommolife/data/datasources/firestore_transactions_datasource.dart';
import 'package:mommolife/domain/entities/clinic_transaction.dart';
import 'package:mommolife/domain/repositories/transactions_repository.dart';

class FirestoreTransactionsRepository implements TransactionsRepository {
  final FirestoreTransactionsDataSource _dataSource;

  FirestoreTransactionsRepository(this._dataSource);

  @override
  Stream<List<ClinicTransaction>> watchAllTransactions() =>
      _dataSource.watchAllTransactions();

  @override
  Stream<List<ClinicTransaction>> watchPatientTransactions(String patientId) =>
      _dataSource.watchPatientTransactions(patientId);

  @override
  Future<void> saveTransaction(ClinicTransaction transaction) =>
      _dataSource.saveTransaction(transaction);

  @override
  Future<void> updateTransactionStatus({
    required String id,
    required String patientId,
    required String status,
  }) =>
      _dataSource.updateTransactionStatus(
        id: id,
        patientId: patientId,
        status: status,
      );

  @override
  Future<void> deleteTransaction({
    required String id,
    required String patientId,
  }) =>
      _dataSource.deleteTransaction(id: id, patientId: patientId);
}