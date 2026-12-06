import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/web/layouts/desktop_layout.dart';

/// Wraps every `/admin/**` page. Blanks the shell until the signed-in user's
/// role resolves, then only renders the admin layout for staff/admin users.
class AdminArea extends ConsumerWidget {
  final Widget child;

  const AdminArea({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return userAsync.when(
      data: (user) {
        if (user == null || !user.isStaff) {
          return Scaffold(
            backgroundColor: AdminColors.pageBg,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Access restricted to staff',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sign in with a staff or admin account to continue.',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          );
        }
        return DesktopLayout(child: child);
      },
      loading: () => const Scaffold(
        backgroundColor: AdminColors.pageBg,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: AdminColors.pageBg,
        body: Center(
          child: Text(
            'Something went wrong reading your account.\n$error',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
      ),
    );
  }
}