/// A patient mood check-in (Home tab mood tracker).
///
/// Mirrors `patients/{patientId}/pregnancies/{pregnancyId}/moods/{moodId}`.
library;

class MoodEntry {
  final String id;
  final String patientId;
  final String mood; // Happy | Calm | Okay | Anxious | Sad
  final String? note;
  final DateTime loggedAt;

  const MoodEntry({
    required this.id,
    required this.patientId,
    required this.mood,
    this.note,
    required this.loggedAt,
  });

  factory MoodEntry.fromMap(String id, String patientId,
      Map<String, dynamic> map) {
    return MoodEntry(
      id: id,
      patientId: patientId,
      mood: map['mood']?.toString() ?? 'Okay',
      note: map['note']?.toString(),
      loggedAt: _toDateTime(map['loggedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'mood': mood,
        'note': note,
        'loggedAt': loggedAt,
      };
}

DateTime _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return DateTime.now();
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return DateTime.now();
  }
}