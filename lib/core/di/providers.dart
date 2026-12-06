import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mommolife/core/constants/api_constants.dart';
import 'package:mommolife/core/network/prediction_api.dart';
import 'package:mommolife/core/services/auth_service.dart';
import 'package:mommolife/core/services/notification_service.dart';
import 'package:mommolife/core/services/patient_account_service.dart';
import 'package:mommolife/core/services/prediction_service.dart';
import 'package:mommolife/core/services/risk_assessment_service.dart';
import 'package:mommolife/core/services/staff_invite_service.dart';
import 'package:mommolife/data/datasources/firestore_appointments_datasource.dart';
import 'package:mommolife/data/datasources/firestore_articles_datasource.dart';
import 'package:mommolife/data/datasources/firestore_events_datasource.dart';
import 'package:mommolife/data/datasources/firestore_chat_datasource.dart';
import 'package:mommolife/data/datasources/firestore_references_datasource.dart';
import 'package:mommolife/data/datasources/firestore_transactions_datasource.dart';
import 'package:mommolife/data/datasources/firestore_users_datasource.dart';
import 'package:mommolife/data/datasources/firestore_notifications_datasource.dart';
import 'package:mommolife/data/datasources/firestore_vitals_datasource.dart';
import 'package:mommolife/data/repositories/appointments_repository.dart';
import 'package:mommolife/data/repositories/articles_repository.dart';
import 'package:mommolife/data/repositories/events_repository.dart';
import 'package:mommolife/data/repositories/notifications_repository.dart';
import 'package:mommolife/data/repositories/auth_repository.dart';
import 'package:mommolife/data/repositories/chat_repository.dart';
import 'package:mommolife/data/repositories/references_repository.dart';
import 'package:mommolife/data/repositories/transactions_repository.dart';
import 'package:mommolife/data/repositories/users_repository.dart';
import 'package:mommolife/data/repositories/vitals_repository.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/entities/app_notification.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/domain/entities/article.dart';
import 'package:mommolife/domain/entities/chat_conversation.dart';
import 'package:mommolife/domain/entities/chat_message.dart';
import 'package:mommolife/domain/entities/clinic_service.dart';
import 'package:mommolife/domain/entities/clinic_transaction.dart';
import 'package:mommolife/domain/entities/event.dart';
import 'package:mommolife/domain/entities/maternity_package.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/entities/pregnancy.dart';
import 'package:mommolife/domain/entities/symptom_entry.dart';
import 'package:mommolife/mobile/models/journal_entry.dart';
import 'package:mommolife/domain/entities/vital_log.dart';
import 'package:mommolife/domain/entities/staff_member.dart';
import 'package:mommolife/domain/repositories/auth_repository.dart' as domain;
import 'package:mommolife/domain/repositories/users_repository.dart'
    as domain_users;
import 'package:mommolife/domain/repositories/vitals_repository.dart'
    as domain_vitals;
import 'package:mommolife/domain/repositories/chat_repository.dart'
    as domain_chat;
import 'package:mommolife/domain/repositories/appointments_repository.dart'
    as domain_appointments;
import 'package:mommolife/domain/repositories/articles_repository.dart'
    as domain_articles;
import 'package:mommolife/domain/repositories/events_repository.dart'
    as domain_events;
import 'package:mommolife/domain/repositories/notifications_repository.dart'
    as domain_notifications;
import 'package:mommolife/domain/repositories/services_repository.dart'
    as domain_services;
import 'package:mommolife/domain/repositories/staff_repository.dart'
    as domain_staff;
import 'package:mommolife/domain/repositories/transactions_repository.dart'
    as domain_transactions;

final authRepositoryProvider = Provider<domain.AuthRepository>((ref) {
  return FirebaseAuthRepository();
});

final usersDataSourceProvider = Provider<FirestoreUsersDataSource>((ref) {
  return FirestoreUsersDataSource();
});

final usersRepositoryProvider = Provider<domain_users.UsersRepository>((ref) {
  return FirestoreUsersRepository(ref.watch(usersDataSourceProvider));
});

final patientsProvider = StreamProvider.autoDispose<List<Patient>>((ref) {
  try {
    return ref.watch(usersDataSourceProvider).watchPatients();
  } catch (_) {
    return Stream<List<Patient>>.value(const <Patient>[]);
  }
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    repository: ref.watch(authRepositoryProvider),
    usersRepository: ref.watch(usersRepositoryProvider),
  );
});

final staffInviteServiceProvider = Provider<StaffInviteService>((ref) {
  return StaffInviteService();
});

/// Creates patient Auth logins from the admin's Add Patient flow without
/// signing the admin out (uses a short-lived secondary Firebase app).
final patientAccountServiceProvider = Provider<PatientAccountService>((ref) {
  return PatientAccountService();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// The single source of truth for the signed-in [AppUser].
///
/// Firebase Auth only provides identity (uid, email, name); the application
/// role lives in the Firestore `users/{uid}` doc. This provider merges the
/// two: the auth stream is followed by each user's Firestore doc stream, so
/// the emitted [AppUser] carries the real role (patient/staff/admin) once
/// the doc resolves. On the free Spark plan custom claims can't be deployed,
/// so the doc is the role source.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  try {
    final authRepo = ref.watch(authRepositoryProvider);
    final usersRepo = ref.watch(usersRepositoryProvider);

    return authRepo.authStateChanges.asyncExpand((user) {
      if (user == null) {
        return Stream<AppUser?>.value(null);
      }
      return usersRepo.watchUser(user.id).map(
            (doc) => user.copyWith(
              role: doc?.role ?? user.role,
              mustChangePassword:
                  doc?.mustChangePassword ?? user.mustChangePassword,
            ),
          );
    });
  } catch (_) {
    // Firebase isn't initialized (e.g. widget tests / mock-data mode):
    // treat everyone as signed out rather than crashing the app.
return Stream<AppUser?>.value(null);
    }
});

/// The signed-in user's id, used as the patient key for the mobile app.
/// Falls back to the demo patient in mock-data mode so the Mother / Chat
/// tabs render even before Firebase auth is wired up.
final mobilePatientIdProvider = Provider<String>((ref) {
  return ref.watch(currentUserProvider).valueOrNull?.id ?? 'demo-user';
});

/// Watches the current patient's profile doc from Firestore.
/// Used by the mobile home screen to read pregnancy info (edd, etc.).
final currentPatientProvider =
    StreamProvider.autoDispose<Patient?>((ref) {
  final patientId = ref.watch(mobilePatientIdProvider);
  try {
    return ref.watch(usersDataSourceProvider).watchPatient(patientId);
  } catch (_) {
    return Stream<Patient?>.value(null);
  }
});

/// Watches the current (isCurrent == true) pregnancy for the mobile patient.
final currentPregnancyProvider =
    StreamProvider.autoDispose<Pregnancy?>((ref) {
  final patientId = ref.watch(mobilePatientIdProvider);
  try {
    return ref.watch(usersDataSourceProvider).watchCurrentPregnancy(patientId);
  } catch (_) {
    return Stream<Pregnancy?>.value(null);
  }
});

/// Admin-tier accounts (users with the `staff` or `admin` role) that can log
/// into the web admin. Complements [staffProvider]'s staff docs.
final staffUsersProvider = StreamProvider.autoDispose<List<AppUser>>((ref) {
  try {
    return ref.watch(usersDataSourceProvider).watchStaffUsers();
  } catch (_) {
    // Firebase isn't initialized (e.g. widget tests / mock-data mode).
    return Stream<List<AppUser>>.value(const <AppUser>[]);
  }
});

// ── Health tracking (vitals + symptoms) ────────────────────────────────
final vitalsDataSourceProvider = Provider<FirestoreVitalsDataSource>((ref) {
  return FirestoreVitalsDataSource();
});

final vitalsRepositoryProvider =
    Provider<domain_vitals.VitalsRepository>((ref) {
  return FirestoreVitalsRepository(ref.watch(vitalsDataSourceProvider));
});

final riskServiceProvider = Provider<RiskAssessmentService>((ref) {
  return const RiskAssessmentService();
});

/// HTTP client for the FastAPI maternal-risk service. Configure with
/// `--dart-define=RISK_API_BASE_URL=...`; empty means local rules only.
final predictionApiProvider = Provider<PredictionApi>((ref) {
  final api = PredictionApi(baseUrl: ApiConstants.riskApiBaseUrl);
  ref.onDispose(api.dispose);
  return api;
});

/// The model-first prediction path with a visible local-rule fallback.
final predictionServiceProvider = Provider<PredictionService>((ref) {
  return PredictionService(
    api: ref.watch(predictionApiProvider),
    fallback: ref.watch(riskServiceProvider),
  );
});

final vitalsForPatientProvider =
    StreamProvider.autoDispose.family<List<VitalLog>, String>((ref, id) {
  return ref.watch(vitalsRepositoryProvider).watchVitals(id);
});

final symptomsForPatientProvider =
    StreamProvider.autoDispose.family<List<SymptomEntry>, String>((ref, id) {
  return ref.watch(vitalsRepositoryProvider).watchSymptoms(id);
});

final journalsForPatientProvider =
    StreamProvider.autoDispose.family<List<JournalEntry>, String>((ref, id) {
  return ref.watch(vitalsRepositoryProvider).watchJournals(id);
});

final highRiskPatientsProvider =
    StreamProvider.autoDispose<List<domain_vitals.HighRiskPatient>>((ref) {
  return ref.watch(vitalsRepositoryProvider).watchHighRiskPatients();
});

// ── Chat / messaging ─────────────────────────────────────────────────
final chatDataSourceProvider = Provider<FirestoreChatDataSource>((ref) {
  return FirestoreChatDataSource();
});

final chatRepositoryProvider = Provider<domain_chat.ChatRepository>((ref) {
  return FirestoreChatRepository(ref.watch(chatDataSourceProvider));
});

final conversationsForUserProvider =
    StreamProvider.autoDispose.family<List<ChatConversation>, String>((ref, userId) {
  return ref.watch(chatRepositoryProvider).watchConversations(userId);
});

final clinicConversationsProvider =
    StreamProvider.autoDispose<List<ChatConversation>>((ref) {
  final staffId = ref.watch(webStaffIdProvider);
  return ref
      .watch(chatRepositoryProvider)
      .watchConversations(staffId);
});

final messagesForConversationProvider =
    StreamProvider.autoDispose.family<List<ChatMessage>, String>((ref, conversationId) {
  return ref.watch(chatRepositoryProvider).watchMessages(conversationId);
});

/// Clinic-side user id for the web admin chat (Ask-a-Midwife). Falls back to
/// the demo clinic identity in mock-data mode.
final webStaffIdProvider = Provider<String>((ref) {
  return ref.watch(currentUserProvider).valueOrNull?.id ?? 'clinic';
});

// ── Appointments (Phase 2 data layer) ─────────────────────────────────
final appointmentsDataSourceProvider =
    Provider<FirestoreAppointmentsDataSource>((ref) {
  return FirestoreAppointmentsDataSource();
});

final appointmentsRepositoryProvider =
    Provider<domain_appointments.AppointmentsRepository>((ref) {
  return FirestoreAppointmentsRepository(
      ref.watch(appointmentsDataSourceProvider));
});

final appointmentsProvider =
    StreamProvider.autoDispose<List<Appointment>>((ref) {
  return ref.watch(appointmentsRepositoryProvider).watchAppointments();
});

final patientAppointmentsProvider =
    StreamProvider.autoDispose.family<List<Appointment>, String>((ref, id) {
  return ref.watch(appointmentsRepositoryProvider).watchPatientAppointments(id);
});

// ── Transactions (billing / receipts) ─────────────────────────────────
final transactionsDataSourceProvider =
    Provider<FirestoreTransactionsDataSource>((ref) {
  return FirestoreTransactionsDataSource();
});

final transactionsRepositoryProvider =
    Provider<domain_transactions.TransactionsRepository>((ref) {
  return FirestoreTransactionsRepository(
      ref.watch(transactionsDataSourceProvider));
});

final transactionsProvider =
    StreamProvider.autoDispose<List<ClinicTransaction>>((ref) {
  return ref.watch(transactionsRepositoryProvider).watchAllTransactions();
});

final patientTransactionsProvider =
    StreamProvider.autoDispose.family<List<ClinicTransaction>, String>(
        (ref, id) {
  return ref
      .watch(transactionsRepositoryProvider)
      .watchPatientTransactions(id);
});

// ── Articles (Phase 2 data layer) ─────────────────────────────────────
final articlesDataSourceProvider =
    Provider<FirestoreArticlesDataSource>((ref) {
  return FirestoreArticlesDataSource();
});

final articlesRepositoryProvider =
    Provider<domain_articles.ArticlesRepository>((ref) {
  return FirestoreArticlesRepository(ref.watch(articlesDataSourceProvider));
});

final articlesProvider = StreamProvider.autoDispose<List<Article>>((ref) {
  return ref.watch(articlesRepositoryProvider).watchArticles();
});

final articleCategoriesProvider =
    StreamProvider.autoDispose<List<ArticleCategory>>((ref) {
  return ref.watch(articlesRepositoryProvider).watchCategories();
});

// ── Events / Seminars ──────────────────────────────────────────────────

final eventsDataSourceProvider =
    Provider<FirestoreEventsDataSource>((ref) {
  return FirestoreEventsDataSource();
});

final eventsRepositoryProvider =
    Provider<domain_events.EventsRepository>((ref) {
  return FirestoreEventsRepository(ref.watch(eventsDataSourceProvider));
});

final eventsProvider = StreamProvider.autoDispose<List<Event>>((ref) {
  return ref.watch(eventsRepositoryProvider).watchEvents();
});

final registeredEventsProvider =
    StreamProvider.autoDispose<List<Event>>((ref) {
  final userId = ref.watch(currentUserProvider).valueOrNull?.id;
  if (userId == null) return const Stream.empty();
  return ref.watch(eventsRepositoryProvider).watchRegisteredEvents(userId);
});

// ── References: services / packages / staff ───────────────────────────
final referencesDataSourceProvider =
    Provider<FirestoreReferenceDataSource>((ref) {
  return FirestoreReferenceDataSource();
});

final servicesRepositoryProvider =
    Provider<domain_services.ServicesRepository>((ref) {
  return FirestoreServicesRepository(ref.watch(referencesDataSourceProvider));
});

final packagesRepositoryProvider =
    Provider<domain_services.PackagesRepository>((ref) {
  return FirestorePackagesRepository(ref.watch(referencesDataSourceProvider));
});

final staffRepositoryProvider = Provider<domain_staff.StaffRepository>((ref) {
  return FirestoreStaffRepository(ref.watch(referencesDataSourceProvider));
});

final servicesProvider =
    StreamProvider.autoDispose<List<ClinicService>>((ref) {
  return ref.watch(servicesRepositoryProvider).watchServices();
});

final packagesProvider =
    StreamProvider.autoDispose<List<MaternityPackage>>((ref) {
  return ref.watch(packagesRepositoryProvider).watchPackages();
});

final staffProvider = StreamProvider.autoDispose<List<StaffMember>>((ref) {
  return ref.watch(staffRepositoryProvider).watchStaff();
});

// ── User lookup for chat accountability ────────────────────────────────
final userLookupProvider = FutureProvider.family<AppUser?, String>((ref, uid) {
  final usersRepo = ref.watch(usersRepositoryProvider);
  return usersRepo.getUser(uid);
});

final userNamesProvider = Provider.family<String, String>((ref, uid) {
  final asyncUser = ref.watch(userLookupProvider(uid));
  return asyncUser.maybeWhen(data: (u) => u?.name.isNotEmpty == true ? u!.name : 'User', orElse: () => 'User');
});

final userInitialsProvider = Provider.family<String, String>((ref, uid) {
  final name = ref.watch(userNamesProvider(uid));
  return name.split(' ').where((n) => n.isNotEmpty).map((n) => n[0]).take(2).join().toUpperCase();
});

// ── Notifications ─────────────────────────────────────────────────────
final notificationsDataSourceProvider =
    Provider<FirestoreNotificationsDataSource>((ref) {
  return FirestoreNotificationsDataSource();
});

final notificationsRepositoryProvider =
    Provider<domain_notifications.NotificationsRepository>((ref) {
  return FirestoreNotificationsRepository(
      ref.watch(notificationsDataSourceProvider));
});

final notificationsProvider =
    StreamProvider.autoDispose<List<AppNotification>>((ref) {
  return ref.watch(notificationsRepositoryProvider).watchAllNotifications();
});

final notificationsForUserProvider =
    StreamProvider.autoDispose.family<List<AppNotification>, String>((ref, userId) {
  return ref.watch(notificationsRepositoryProvider).watchUserNotifications(userId);
});

final unreadNotificationCountProvider =
    StreamProvider.autoDispose<int>((ref) {
  final userId = ref.watch(currentUserProvider).valueOrNull?.id;
  if (userId == null) return Stream.value(0);
  return ref.watch(notificationsRepositoryProvider).watchUnreadCount(userId);
});