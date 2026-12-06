class ApiConstants {
  ApiConstants._();

  static const String baseUrl = '';

  /// Base URL of the FastAPI maternal-risk prediction service.
  ///
  /// Set at build time, for example:
  /// `flutter run -d chrome --dart-define=RISK_API_BASE_URL=http://127.0.0.1:8000`
  /// or the Render URL. When empty, the app uses the local rule fallback.
  static const String riskApiBaseUrl =
      String.fromEnvironment('RISK_API_BASE_URL', defaultValue: '');

  /// Base URL of the deployed Cloud Functions for the `inviteStaff` endpoint.
  ///
  /// Points at the deployed 1st-gen function
  /// (`https://<region>-<project>.cloudfunctions.net`) so the invite email is
  /// delivered by the `inviteStaff` function. Leave empty to disable the email
  /// channel: invites then show the generated password so an admin can forward
  /// it manually.
  static const String staffInviteFunctionBaseUrl =
      'https://us-central1-mommalife-a90aa.cloudfunctions.net';
}
