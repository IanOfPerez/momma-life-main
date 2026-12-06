import 'package:mommolife/domain/entities/clinic_transaction.dart';

abstract interface class TransactionsRepository {
  Stream<List<ClinicTransaction>> watchAllTransactions();

  Stream<List<ClinicTransaction>> watchPatientTransactions(String patientId);

  Future<void> saveTransaction(ClinicTransaction transaction);

  Future<void> updateTransactionStatus({
    required String id,
    required String patientId,
    required String status,
  });

  Future<void> deleteTransaction({
    required String id,
    required String patientId,
  });
}