/// Seminar / event offered by the clinic.
///
/// Mirrors the Firestore `events/{eventId}` doc.
library;

class Event {
  final String id;
  final String title;
  final String description;
  final String location;
  final String type; // 'online' | 'clinic'
  final DateTime startsAt;
  final DateTime? endsAt;
  final String status; // 'draft' | 'published' | 'cancelled'
  final String? coverImage;
  final int capacity;
  final int registeredCount;
  final DateTime? createdAt;

  const Event({
    required this.id,
    required this.title,
    this.description = '',
    this.location = '',
    this.type = 'clinic',
    required this.startsAt,
    this.endsAt,
    this.status = 'published',
    this.coverImage,
    this.capacity = 0,
    this.registeredCount = 0,
    this.createdAt,
  });

  factory Event.fromMap(String id, Map<String, dynamic> map) {
    return Event(
      id: id,
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      location: map['location']?.toString() ?? '',
      type: map['type']?.toString() ?? 'clinic',
      startsAt: _toDateTime(map['startsAt']) ?? DateTime.now(),
      endsAt: _toDateTime(map['endsAt']),
      status: map['status']?.toString() ?? 'published',
      coverImage: map['coverImage']?.toString(),
      capacity: (map['capacity'] as num?)?.toInt() ?? 0,
      registeredCount: (map['registeredCount'] as num?)?.toInt() ?? 0,
      createdAt: _toDateTime(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
        'location': location,
        'type': type,
        'startsAt': startsAt,
        'endsAt': endsAt,
        'status': status,
        'coverImage': coverImage,
        'capacity': capacity,
        'registeredCount': registeredCount,
        'createdAt': createdAt,
      };

  Event copyWith({
    String? title,
    String? description,
    String? location,
    String? type,
    DateTime? startsAt,
    DateTime? endsAt,
    String? status,
    String? coverImage,
    int? capacity,
    int? registeredCount,
  }) =>
      Event(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        location: location ?? this.location,
        type: type ?? this.type,
        startsAt: startsAt ?? this.startsAt,
        endsAt: endsAt ?? this.endsAt,
        status: status ?? this.status,
        coverImage: coverImage ?? this.coverImage,
        capacity: capacity ?? this.capacity,
        registeredCount: registeredCount ?? this.registeredCount,
        createdAt: createdAt,
      );
}

DateTime? _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return null;
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return DateTime.tryParse(value.toString());
  }
}
