import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:mommolife/core/constants/api_constants.dart';

/// Outcome of a staff invite request.
///
/// [ok] is true when the backend Cloud Function created the account (with the
/// auth tier granted). [emailSent] is whether the invite email was delivered
/// by the backend. [password] holds the temporary password — reused to show
/// the admin the credentials whenever the email channel is unavailable.
class StaffInviteResult {
  final bool ok;
  final String? userId;
  final String? password;
  final bool emailSent;
  final String? error;

  const StaffInviteResult({
    required this.ok,
    this.userId,
    this.password,
    this.emailSent = false,
    this.error,
  });
}

/// Creates the login account for an invited staff/admin and asks the backend
/// to email the temporary password.
///
/// The account can't be created with `FirebaseAuth.createUserWithEmailAndPassword`
/// from the web client: that would sign the current admin out of their session.
/// Instead this calls the `inviteStaff` Cloud Function, which uses the Admin
/// SDK to create the account, grant the role claim, and (if SMTP is configured)
/// deliver the invite email with the password. The signed-in admin's ID token
/// is sent as proof of authorization; the function only accepts admins.
class StaffInviteService {
  /// Generates a strong temporary password with at least one uppercase,
  /// lowercase, digit and symbol.
  static String generatePassword({int length = 14}) {
    const upper = 'ABCDEFGHJKMNPQRSTUVWXYZ';
    const lower = 'abcdefghijkmnopqrstuvwxyz';
    const digits = '23456789';
    const symbols = '!@#\$%&*';
    final rnd = Random.secure();
    final chunks = [upper, lower, digits, symbols]
        .map((pool) => pool[rnd.nextInt(pool.length)])
        .toList();
    final all = upper + lower + digits + symbols;
    while (chunks.length < length) {
      chunks.add(all[rnd.nextInt(all.length)]);
    }
    for (var i = chunks.length - 1; i > 0; i--) {
      final j = rnd.nextInt(i + 1);
      final tmp = chunks[i];
      chunks[i] = chunks[j];
      chunks[j] = tmp;
    }
    return chunks.join();
  }

  Future<StaffInviteResult> invite({
    required String name,
    required String email,
    required String role,
    String? password,
    String specialty = '',
    String phone = '',
  }) async {
    final generated =
        (password == null || password.length < 6) ? generatePassword() : password;

    final baseUrl = ApiConstants.staffInviteFunctionBaseUrl;
    if (baseUrl.isEmpty) {
      // No backend configured yet: the caller records the staff doc and shows
      // the generated password so an admin can forward it manually.
      return StaffInviteResult(
        ok: false,
        password: generated,
        emailSent: false,
        error: 'invite function not configured',
      );
    }

    String? idToken;
    try {
      idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    } catch (_) {
      // Firebase isn't initialized (e.g. widget tests / mock-data mode).
    }

    try {
      final uri = Uri.parse(
          '${baseUrl.replaceAll(RegExp(r'/$'), '')}/inviteStaff');
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              if (idToken != null && idToken.isNotEmpty)
                'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({
              'name': name,
              'email': email,
              'role': role,
              'password': generated,
              'specialty': specialty,
              'phone': phone,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return StaffInviteResult(
          ok: true,
          userId: body['uid'] as String?,
          password: (body['password'] as String?) ?? generated,
          emailSent: body['emailSent'] as bool? ?? false,
        );
      }
      return StaffInviteResult(
        ok: false,
        password: generated,
        emailSent: false,
        error: 'backend returned ${response.statusCode}',
      );
    } catch (e) {
      return StaffInviteResult(
        ok: false,
        password: generated,
        emailSent: false,
        error: e.toString(),
      );
    }
  }
}