import '../database/app_database.dart';
import '../repositories/auth_repository.dart';
import '../repositories/firebase_auth_repository.dart';
import '../repositories/firestore_notification_repository.dart';
import '../repositories/firestore_profile_repository.dart';
import '../repositories/firestore_report_repository.dart';
import '../repositories/help_repository.dart';
import '../repositories/in_memory_auth_repository.dart';
import '../repositories/in_memory_notification_repository.dart';
import '../repositories/in_memory_profile_repository.dart';
import '../repositories/in_memory_report_repository.dart';
import '../repositories/local_help_repository.dart';
import '../repositories/local_report_repository.dart';
import '../repositories/notification_preferences_repository.dart';
import '../repositories/notification_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/report_repository.dart';
import '../repositories/staff_report_repository.dart';
import 'connectivity_service.dart';
import 'report_sync_service.dart';

class AppServices {
  const AppServices({
    required this.auth,
    required this.reports,
    required this.staffReports,
    required this.notifications,
    required this.notificationPreferences,
    required this.profile,
    required this.help,
    this.database,
    this.syncService,
  });

  final AuthRepository auth;
  final ReportRepository reports;
  final StaffReportRepository staffReports;
  final NotificationRepository notifications;
  final NotificationPreferencesRepository notificationPreferences;
  final ProfileRepository profile;
  final HelpRepository help;
  final AppDatabase? database;
  final ReportSyncService? syncService;

  factory AppServices.inMemory() {
    final auth = InMemoryAuthRepository();
    final notifications = InMemoryNotificationRepository(auth);
    final reports = InMemoryReportRepository(auth);

    return AppServices(
      auth: auth,
      reports: reports,
      staffReports: reports,
      notifications: notifications,
      notificationPreferences: notifications,
      profile: InMemoryProfileRepository(auth),
      help: LocalHelpRepository(),
    );
  }

  static Future<AppServices> firebase(
    FirebaseAuthRepository auth,
  ) async {
    final database = AppDatabase();
    final connectivity = ConnectivityService();
    final cloudReports = FirestoreReportRepository(auth);

    final localReports = LocalReportRepository(
      database: database,
      currentUserId: () => auth.currentUser?.id ?? '',
    );

    final syncService = ReportSyncService(
      auth: auth,
      localReports: localReports,
      cloudReports: cloudReports,
      connectivity: connectivity,
    );

    await syncService.initialize();

    final notifications = FirestoreNotificationRepository(auth);

    return AppServices(
      auth: auth,
      reports: localReports,
      staffReports: cloudReports,
      notifications: notifications,
      notificationPreferences: notifications,
      profile: FirestoreProfileRepository(auth),
      help: LocalHelpRepository(),
      database: database,
      syncService: syncService,
    );
  }
}
