import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/web/layouts/admin_area.dart';
import 'package:mommolife/web/screens/auth/login/admin_login_screen.dart';
import 'package:mommolife/web/screens/auth/register/admin_register_screen.dart';
import 'package:mommolife/web/screens/backup/backup_screen.dart';
import 'package:mommolife/web/screens/dashboard/admin_dashboard_screen.dart';
import 'package:mommolife/web/screens/dashboard/staff_dashboard_screen.dart';
import 'package:mommolife/web/screens/patients/patients_screen.dart';
import 'package:mommolife/web/screens/patients/patient_detail_screen.dart';
import 'package:mommolife/web/screens/patients/appointment_detail_screen.dart';
import 'package:mommolife/web/screens/patients/appointment_edit_screen.dart';
import 'package:mommolife/web/screens/appointments/admin_appointments_screen.dart';
import 'package:mommolife/web/screens/messages/messages_screen.dart';
import 'package:mommolife/web/screens/articles/articles_screen.dart';
import 'package:mommolife/web/screens/articles/article_detail_screen.dart';
import 'package:mommolife/web/screens/articles/article_edit_screen.dart';
import 'package:mommolife/web/screens/packages/packages_screen.dart';
import 'package:mommolife/web/screens/reports/reports_hub_screen.dart';
import 'package:mommolife/web/screens/staff/staff_screen.dart';
import 'package:mommolife/web/screens/services/services_screen.dart';
import 'package:mommolife/web/screens/users/users_screen.dart';
import 'package:mommolife/web/screens/pos/pos_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

/// Admin area guard: requires a signed-in staff/admin-tier user.
bool _canEnterAdmin(AppUser? user) => user != null && user.isStaff;

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);

  // Re-evaluate the redirect whenever auth/Firestore role state changes.
  ref.listen(currentUserProvider, (_, _) {
    refresh.value++;
  });

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/admin/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final user = ref.read(currentUserProvider).value;
      final location = state.matchedLocation;
      final isAuthPage =
          location == '/admin/login' || location == '/admin/register';

      if (!_canEnterAdmin(user)) {
        // Guests and patients land back on the login page.
        return isAuthPage ? null : '/admin/login';
      }
      if (user != null && user.role == UserRole.staff) {
        if (location.startsWith('/admin/staff') ||
            location.startsWith('/admin/users') ||
            location.startsWith('/admin/reports') ||
            location.startsWith('/admin/articles')) {
          return '/admin/dashboard';
        }
      }
      // A signed-in staff/admin user doesn't belong on the login page.
      if (isAuthPage) {
        return '/admin/dashboard';
      }
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text('Page not found', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey.shade400)),
          const SizedBox(height: 8),
          Text(state.matchedLocation, style: TextStyle(fontSize: 14, color: Colors.grey.shade400)),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => context.go('/admin/dashboard'),
            child: const Text('Go to Dashboard'),
          ),
        ],
      ),
    ),
  ),
  routes: [
    GoRoute(
      path: '/admin/login',
      builder: (context, state) => const AdminLoginScreen(),
    ),
    GoRoute(
      path: '/admin/register',
      builder: (context, state) => const AdminRegisterScreen(),
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) => AdminArea(child: child),
      routes: [
        GoRoute(
          path: '/admin/dashboard',
          pageBuilder: (context, state) => NoTransitionPage(
            child: ref.read(currentUserProvider).value?.role == UserRole.admin
                ? const AdminDashboardScreen()
                : const StaffDashboardScreen(),
          ),
        ),
        GoRoute(
          path: '/admin/patients',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: PatientsScreen(),
          ),
          routes: [
            GoRoute(
              path: ':id',
              pageBuilder: (context, state) => NoTransitionPage(
                child: PatientDetailScreen(patientId: state.pathParameters['id']!),
              ),
              routes: [
                GoRoute(
                  path: 'appointment/:appointmentId',
                  pageBuilder: (context, state) => NoTransitionPage(
                    child: AppointmentDetailScreen(
                      patientId: state.pathParameters['id']!,
                      appointmentId: state.pathParameters['appointmentId']!,
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      pageBuilder: (context, state) => NoTransitionPage(
                        child: AppointmentEditScreen(
                          patientId: state.pathParameters['id']!,
                          appointmentId: state.pathParameters['appointmentId']!,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/admin/pos',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: TransactionsScreen(),
          ),
        ),
        GoRoute(
          path: '/admin/staff',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: StaffScreen(),
          ),
        ),
        GoRoute(
          path: '/admin/appointments',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: AdminAppointmentsScreen(),
          ),
        ),
        GoRoute(
          path: '/admin/location',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: _PlaceholderScreen(title: 'Location'),
          ),
        ),
        GoRoute(
          path: '/admin/services',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ServicesScreen(),
          ),
        ),
        GoRoute(
          path: '/admin/packages',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: PackagesScreen(),
          ),
        ),
        GoRoute(
          path: '/admin/messages',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: MessagesScreen(),
          ),
        ),
        GoRoute(
          path: '/admin/articles',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ArticlesScreen(),
          ),
          routes: [
            GoRoute(
              path: 'new',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: ArticleEditScreen(),
              ),
            ),
            GoRoute(
              path: ':id',
              pageBuilder: (context, state) => NoTransitionPage(
                child: ArticleDetailScreen(
                    articleId: state.pathParameters['id']!),
              ),
              routes: [
                GoRoute(
                  path: 'edit',
                  pageBuilder: (context, state) => NoTransitionPage(
                    child: ArticleEditScreen(
                        articleId: state.pathParameters['id']!),
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/admin/users',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: UsersScreen(),
          ),
        ),
        GoRoute(
          path: '/admin/reports',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ReportsHubScreen(),
          ),
        ),
        GoRoute(
          path: '/admin/backup',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: BackupScreen(),
          ),
        ),
      ],
    ),
  ],
  );
});

class _PlaceholderScreen extends StatelessWidget {
  final String title;
  const _PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.construction, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey.shade400)),
          const SizedBox(height: 8),
          Text('Coming Soon', style: TextStyle(fontSize: 14, color: Colors.grey.shade400)),
        ],
      ),
    );
  }
}
