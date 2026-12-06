import 'package:mommolife/domain/entities/event.dart';

abstract interface class EventsRepository {
  Stream<List<Event>> watchEvents();
  Stream<List<Event>> watchRegisteredEvents(String userId);
  Future<void> registerForEvent(String eventId, String userId);
  Future<void> unregisterFromEvent(String eventId, String userId);
  Future<bool> isRegistered(String eventId, String userId);
}
