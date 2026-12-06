/// A clinic appointment.
///
/// Stored in Firestore at `patients/{patientId}/appointments/{id}`.
/// `pregnancyId` is an optional field inside the document (not a path
/// segment), so appointments can exist independently of a pregnancy.
/// Status transitions: `Schedule` → `Confirmed` → `Completed`
/// (or `Cancelled` with a reason).
library;

class Appointment {
  final String id;
  final String patientId;
  final String? pregnancyId;
  final DateTime startAt;
  final String service;
  final List<String> services;
  final String mode; // In-Person | Online
  final String status; // Schedule | Confirmed | Completed | Cancelled | No-show
  final String? reason; // cancellation reason
  final bool walkIn;

  const Appointment({
    required this.id,
    required this.patientId,
    this.pregnancyId,
    required this.startAt,
    required this.service,
    this.services = const [],
    this.mode = 'In-Person',
    this.status = 'Schedule',
    this.reason,
    this.walkIn = false,
  });

  Appointment copyWith({
    DateTime? startAt,
    String? service,
    List<String>? services,
    String? mode,
    String? status,
    String? reason,
    bool? walkIn,
  }) =>
      Appointment(
        id: id,
        patientId: patientId,
        pregnancyId: pregnancyId,
        startAt: startAt ?? this.startAt,
        service: service ?? this.service,
        services: services ?? this.services,
        mode: mode ?? this.mode,
        status: status ?? this.status,
        reason: reason ?? this.reason,
        walkIn: walkIn ?? this.walkIn,
      );

  factory Appointment.fromMap(String id, String patientId,
      Map<String, dynamic> map) {
    final serviceList = (map['services'] as List?)?.cast<String>() ?? const <String>[];
    final singleService = map['service']?.toString() ?? '';
    final resolvedServices =
        serviceList.isNotEmpty ? serviceList : (singleService.isNotEmpty ? [singleService] : const <String>[]);
    final resolvedService =
        resolvedServices.isNotEmpty ? resolvedServices.join(', ') : singleService;

    return Appointment(
      id: id,
      patientId: patientId,
      pregnancyId: map['pregnancyId']?.toString(),
      startAt: _toDateTime(map['startAt']),
      service: resolvedService,
      services: resolvedServices,
      mode: map['mode']?.toString() ?? 'In-Person',
      status: map['status']?.toString() ?? 'Schedule',
      reason: map['reason']?.toString(),
      walkIn: map['walkIn'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'pregnancyId': pregnancyId,
        'startAt': startAt,
        'service': service,
        'services': services,
        'mode': mode,
        'status': status,
        'reason': reason,
        'walkIn': walkIn,
      };

  bool get isUpcoming =>
      status != 'Completed' &&
      status != 'Cancelled' &&
      status != 'No-show' &&
      startAt.isAfter(DateTime.now().subtract(const Duration(hours: 1)));
}

DateTime _toDateTime(dynamic value) {
  if (value == null) return DateTime.now();
  if (value is DateTime) {
    return _rebuild(value) ?? value;
  }
  try {
    final raw = value.toDate();
    if (raw is DateTime) {
      return _rebuild(raw) ?? raw;
    }
  } catch (_) {}
  final parsed = value is String ? DateTime.tryParse(value) : null;
  return parsed ?? DateTime.now();
}

/// Rebuilds a [DateTime] from milliseconds, so the returned value is always a
/// genuine dart:core DateTime even when [value] crossed a JS/web interop
/// boundary (Firestore timestamps, native JS Dates) and its getters are not
/// fully wired up.
DateTime? _rebuild(DateTime value) {
  try {
    return DateTime.fromMillisecondsSinceEpoch(
      value.millisecondsSinceEpoch,
      isUtc: value.isUtc,
    );
  } catch (_) {
    return null;
  }
}
