import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mommolife/core/utils/formatters.dart';
import 'package:mommolife/data/datasources/firestore_transactions_datasource.dart';
import 'package:mommolife/domain/entities/clinic_transaction.dart';
import 'package:mommolife/web/screens/patients/patient_detail_screen.dart';
import 'package:mommolife/web/screens/pos/pos_screen.dart';
import 'package:mommolife/web/screens/reports/reports_screen.dart';

void main() {
  group('Formatters', () {
    test('currency formats peso with two decimals', () {
      expect(Formatters.currency(1200), '₱1,200.00');
      expect(Formatters.currency(150), '₱150.00');
      expect(Formatters.currency(8000), '₱8,000.00');
    });
  });

  group('ClinicTransaction', () {
    test('toMap/fromMap roundtrip preserves snapshot items', () {
      final now = DateTime(2026, 9, 6, 9, 30);
      final txn = ClinicTransaction(
        id: 'TXN-12345',
        patientId: 'p1',
        patientName: 'Maria Santos',
        items: const [
          TransactionItemSnapshot(
              serviceId: 'svc-1', name: 'Prenatal Checkup', price: 1200),
          TransactionItemSnapshot(
              serviceId: 'pkg-1',
              name: 'Birthing Package A',
              price: 25000,
              isPackage: true),
        ],
        totalAmount: 26200,
        paymentMethod: 'GCash',
        reference: 'REF-001',
        datetime: now,
        createdAt: now,
        walkIn: false,
      );

      final decoded =
          ClinicTransaction.fromMap(txn.id, 'p1', txn.toMap());

      expect(decoded.id, 'TXN-12345');
      expect(decoded.patientId, 'p1');
      expect(decoded.patientName, 'Maria Santos');
      expect(decoded.items, hasLength(2));
      expect(decoded.items.first.name, 'Prenatal Checkup');
      expect(decoded.items.first.price, 1200);
      expect(decoded.items.last.isPackage, isTrue);
      expect(decoded.totalAmount, 26200);
      expect(decoded.paymentMethod, 'GCash');
      expect(decoded.reference, 'REF-001');
      expect(decoded.description, contains('Prenatal Checkup'));
      expect(decoded.walkIn, isFalse);
    });

    test('description joins quantities', () {
      final txn = ClinicTransaction(
        id: 'TXN-1',
        patientId: 'p1',
        patientName: 'A',
        items: const [
          TransactionItemSnapshot(
              serviceId: 's1', name: 'Vaccination', price: 600, quantity: 3),
        ],
        totalAmount: 1800,
        paymentMethod: 'Cash',
        datetime: DateTime(2026),
        createdAt: DateTime(2026),
      );
      expect(txn.description, 'Vaccination (x3)');
    });
  });

  group('FirestoreTransactionsDataSource (memory mode)', () {
    test('watchAll + watchPatient + save + status update', () async {
      final ds = FirestoreTransactionsDataSource();

      final all = await ds.watchAllTransactions().first;
      expect(all.map((t) => t.id), containsAll(['TXN-1001', 'TXN-1002']));

      final patient = await ds.watchPatientTransactions('1').first;
      expect(patient.map((t) => t.id), ['TXN-1001']);

      final now = DateTime.now();
      await ds.saveTransaction(ClinicTransaction(
        id: 'TXN-NEW',
        patientId: '7',
        patientName: 'New Patient',
        items: const [
          TransactionItemSnapshot(
              serviceId: 's2', name: 'Ultrasound', price: 2500),
        ],
        totalAmount: 2500,
        paymentMethod: 'Cash',
        datetime: now,
        createdAt: now,
      ));

      final afterSave = await ds.watchAllTransactions().first;
      expect(afterSave.any((t) => t.id == 'TXN-NEW'), isTrue);

      await ds.updateTransactionStatus(
          id: 'TXN-NEW', patientId: '7', status: 'Refunded');
      final refunded = await ds.watchPatientTransactions('7').first;
      expect(refunded.single.status, 'Refunded');
    });

    test('walk-in transactions live under the shared segment', () async {
      final ds = FirestoreTransactionsDataSource();
      final walkIns = await ds.watchPatientTransactions('__walkins__').first;
      expect(walkIns.any((t) => t.id == 'TXN-1002'), isTrue);
    });
  });

  group('TransactionsScreen (POS)', () {
    testWidgets('has no history view, and checkout saves a receipt',
        (tester) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(
        child: MaterialApp(home: Scaffold(body: TransactionsScreen())),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(TransactionsScreen), findsOneWidget);
      expect(find.text('Transaction History'), findsNothing);

      // Add the first seeded service to the cart.
      expect(find.text('Prenatal Checkup'), findsOneWidget);
      await tester.tap(find.text('Prenatal Checkup'));
      await tester.pump();

      // Completing without a patient or walk-in name is blocked.
      await tester.tap(find.text('Complete Transaction & Print Receipt'));
      await tester.pump();
      expect(find.text('Select a patient or enter a walk-in name first.'),
          findsOneWidget);

      // Enter a walk-in name, amount paid (Cash is default), and complete.
      await tester.enterText(
          find.byKey(const Key('walkInNameField')), 'Maria Santos');
      await tester.enterText(
          find.byKey(const Key('amountPaidField')), '1500');
      await tester.pump();
      await tester.tap(find.text('Complete Transaction & Print Receipt'));
      await tester.pumpAndSettle();

      expect(find.text('Official Receipt / Invoice'), findsOneWidget);
      expect(find.text('Maria Santos'), findsWidgets);
      expect(find.text('₱1,200.00'), findsWidgets);
      expect(find.text('₱300.00'), findsOneWidget); // change
    });
  });

  group('PatientDetailScreen transactions tab', () {
    testWidgets('lists the patient transactions from Firestore memory',
        (tester) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(
        child: MaterialApp(home: Scaffold(body: PatientDetailScreen(patientId: '1'))),
      ));
      await tester.pumpAndSettle();

      // Switch to the Transactions tab (tab index 1).
      await tester.tap(find.text('Transactions'));
      await tester.pumpAndSettle();

      expect(find.text('Pre-Natal Services'), findsOneWidget);
      expect(find.text('₱150.00'), findsOneWidget);
    });
  });

  group('ReportsScreen transactions report', () {
    testWidgets('shows real transactions and computed totals', (tester) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const ProviderScope(
        child: MaterialApp(home: Scaffold(body: ReportsScreen())),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Transactions Report'), findsOneWidget);
      expect(find.text('TXN-1001'), findsOneWidget);
      // 150 (TXN-1001) + 8,000 (TXN-1002) → Total Sales card.
      expect(find.text('₱8,150.00'), findsOneWidget);
    });
  });
}