import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/router/app_router.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/web/screens/patients/patients_screen.dart';
import 'package:mommolife/web/widgets/add_patient_dialog.dart';

void _drainLayoutExceptions(WidgetTester tester) {
  while (tester.takeException() != null) {}
}

Future<GoRouter> _pumpRouter(WidgetTester tester, AppUser user) async {
  tester.view.physicalSize = const Size(1600, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  late GoRouter router;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Stream.value(user)),
      ],
      child: Builder(
        builder: (context) {
          router = ProviderScope.containerOf(context).read(routerProvider);
          return MaterialApp.router(routerConfig: router);
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  _drainLayoutExceptions(tester);
  return router;
}

void main() {
  testWidgets('tapping New Patient opens the AddPatientDialog', (tester) async {
    final router = await _pumpRouter(
      tester,
      const AppUser(
        id: 'admin-1',
        email: 'a@mommalife.com',
        name: 'Admin',
        role: UserRole.admin,
      ),
    );

    router.go('/admin/patients');
    await tester.pumpAndSettle();
    _drainLayoutExceptions(tester);
    expect(find.byType(PatientsScreen), findsOneWidget);

    final newPatientButton =
        find.widgetWithText(ElevatedButton, 'New Patient');
    expect(newPatientButton, findsOneWidget);

    await tester.tap(newPatientButton);
    await tester.pumpAndSettle();

    final exception = tester.takeException();
    if (exception != null) fail('Dialog threw: $exception');
    expect(find.byType(AddPatientDialog, skipOffstage: false), findsOneWidget,
        reason: 'AddPatientDialog should be visible after tapping New Patient');
  });
}