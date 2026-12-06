import 'package:flutter/material.dart';

class JournalEntry {
  final String id;
  final DateTime date;
  final String mood;
  final String term;
  final String note;

  const JournalEntry({
    required this.id,
    required this.date,
    required this.mood,
    required this.term,
    required this.note,
  });

  factory JournalEntry.fromMap(String id, Map<String, dynamic> map) {
    return JournalEntry(
      id: id,
      date: _toDateTime(map['date']),
      mood: map['mood']?.toString() ?? 'Okay',
      term: map['term']?.toString() ?? '',
      note: map['note']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'date': date,
        'mood': mood,
        'term': term,
        'note': note,
      };
}

DateTime _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return DateTime.now();
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return DateTime.tryParse(value.toString()) ?? DateTime.now();
  }
}

class JournalData {
  static String emojiFor(String mood) {
    switch (mood) {
      case 'Happy':
        return '😊';
      case 'Calm':
        return '😌';
      case 'Okay':
        return '😐';
      case 'Anxious':
        return '😟';
      case 'Sad':
        return '😢';
      default:
        return '😊';
    }
  }

  static Color moodBg(String mood) {
    switch (mood) {
      case 'Happy':
        return const Color(0xFFECFDF5);
      case 'Calm':
        return const Color(0xFFEFF6FF);
      case 'Okay':
        return const Color(0xFFFFFBEB);
      case 'Anxious':
        return const Color(0xFFFFF7ED);
      case 'Sad':
        return const Color(0xFFFFF1F2);
      default:
        return const Color(0xFFF9FAFB);
    }
  }

  static Color moodText(String mood) {
    switch (mood) {
      case 'Happy':
        return const Color(0xFF065F46);
      case 'Calm':
        return const Color(0xFF1E40AF);
      case 'Okay':
        return const Color(0xFF92400E);
      case 'Anxious':
        return const Color(0xFF9A3412);
      case 'Sad':
        return const Color(0xFF9F1239);
      default:
        return const Color(0xFF374151);
    }
  }

  static Color moodBorder(String mood) {
    switch (mood) {
      case 'Happy':
        return const Color(0xFFA7F3D0);
      case 'Calm':
        return const Color(0xFFBFDBFE);
      case 'Okay':
        return const Color(0xFFFDE68A);
      case 'Anxious':
        return const Color(0xFFFED7AA);
      case 'Sad':
        return const Color(0xFFFECDD3);
      default:
        return const Color(0xFFE5E7EB);
    }
  }

  static final sampleEntries = [
    JournalEntry(
      id: '1',
      date: DateTime(2026, 1, 26, 9, 30),
      mood: 'Happy',
      term: 'Trimester 2: 15w 5d',
      note: 'Felt baby kick for the very first time during morning meditation! Absolutely overjoyed and filled with love.',
    ),
    JournalEntry(
      id: '2',
      date: DateTime(2026, 1, 24, 16, 15),
      mood: 'Calm',
      term: 'Trimester 2: 15w 3d',
      note: 'Enjoyed a warm chamomile tea and prenatal stretching session. Feeling physically relaxed and rested.',
    ),
    JournalEntry(
      id: '3',
      date: DateTime(2026, 1, 21, 20, 0),
      mood: 'Anxious',
      term: 'Trimester 2: 15w 0d',
      note: 'Slight back strain today. Doctor reassured me that gentle walks and warm compresses will ease the tension.',
    ),
  ];

  static const allMoods = ['Happy', 'Calm', 'Okay', 'Anxious', 'Sad'];

  static String formatDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  static String formatTime(DateTime d) {
    final h = d.hour;
    final ampm = h >= 12 ? 'PM' : 'AM';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final min = d.minute.toString().padLeft(2, '0');
    return '$h12:$min $ampm';
  }
}
