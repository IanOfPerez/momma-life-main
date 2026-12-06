import 'package:intl/intl.dart';

/// Computes a patient's age from the date-of-birth string used by the app
/// (`dd MMM yyyy`, for example `12 May 1996`).
///
/// Returns `null` when the value is empty or cannot be parsed, so callers can
/// ask the user for the age instead of guessing a model input.
int? ageFromDob(String dob) {
  if (dob.trim().isEmpty) return null;
  try {
    final date = DateFormat('dd MMM yyyy').parseStrict(dob.trim());
    final now = DateTime.now();
    var age = now.year - date.year;
    if (now.month < date.month ||
        (now.month == date.month && now.day < date.day)) {
      age--;
    }
    return age > 0 ? age : null;
  } catch (_) {
    return null;
  }
}
