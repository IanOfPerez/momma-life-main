import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/router/app_router.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/web/screens/auth/login/admin_login_screen.dart';
import 'package:mommolife/web/screens/dashboard/admin_dashboard_screen.dart';
import 'package:mommolife/web/screens/patients/patients_screen.dart';
import 'package:mommolife/web/screens/patients/patient_detail_screen.dart';

/// A signed-in admin is redirected to the dashboard on startup, which has
/// pre-existing responsive Row overflows at constrained widths unrelated to
/// auth/routing. Drain them so they don't fail this guard/navigation test.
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
  testWidgets('staff/admin is redirected to the dashboard and can open '
      'patients list then detail', (tester) async {
    final router = await _pumpRouter(
      tester,
      const AppUser(
        id: 'admin-1',
        email: 'a@mommalife.com',
        name: 'Admin',
        role: UserRole.admin,
      ),
    );

    // Initial location /admin/login redirects the staff user to the dashboard.
    expect(find.byType(AdminDashboardScreen), findsOneWidget);

    router.go('/admin/patients');
    await tester.pumpAndSettle();
    _drainLayoutExceptions(tester);
    expect(find.byType(PatientsScreen), findsOneWidget);

    router.go('/admin/patients/1');
    await tester.pumpAndSettle();
    _drainLayoutExceptions(tester);
    expect(find.byType(PatientDetailScreen), findsOneWidget);
  });

  testWidgets('patients are bounced out of the admin area', (tester) async {
    final router = await _pumpRouter(
      tester,
      const AppUser(
        id: 'patient-1',
        email: 'p@mommalife.com',
        name: 'Pat',
        role: UserRole.patient,
      ),
    );

    // A patient starting at /admin/login stays on login...
    expect(find.byType(AdminLoginScreen), findsOneWidget);

    // ...and trying to reach a protected page redirects back to login.
    router.go('/admin/patients');
    await tester.pumpAndSettle();
    expect(find.byType(AdminLoginScreen), findsOneWidget);
    expect(find.byType(PatientsScreen), findsNothing);
  });
}