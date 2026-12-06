import 'package:mommolife/data/datasources/firestore_events_datasource.dart';
import 'package:mommolife/domain/entities/event.dart';
import 'package:mommolife/domain/repositories/events_repository.dart';

class FirestoreEventsRepository implements EventsRepository {
  final FirestoreEventsDataSource _dataSource;

  FirestoreEventsRepository(this._dataSource);

  @override
  Stream<List<Event>> watchEvents() => _dataSource.watchEvents();

  @override
  Stream<List<Event>> watchRegisteredEvents(String userId) =>
      _dataSource.watchRegisteredEvents(userId);

  @override
  Future<void> registerForEvent(String eventId, String userId) =>
      _dataSource.registerForEvent(eventId, userId);

  @override
  Future<void> unregisterFromEvent(String eventId, String userId) =>
      _dataSource.unregisterFromEvent(eventId, userId);

  @override
  Future<bool> isRegistered(String eventId, String userId) =>
      _dataSource.isRegistered(eventId, userId);
}
