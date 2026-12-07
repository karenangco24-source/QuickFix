import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DataClassName('LocalReportRow')
class LocalReports extends Table {
  TextColumn get id => text()();
  TextColumn get reporterId => text()();
  TextColumn get reporterName => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  TextColumn get category => text()();
  TextColumn get location => text()();
  TextColumn get status => text()();
  IntColumn get submittedAt => integer()();
  TextColumn get photoPath => text().nullable()();
  BlobColumn get photoBytes => blob().nullable()();
  TextColumn get statusNote => text().nullable()();
  TextColumn get proofPhotoPath => text().nullable()();
  TextColumn get updatedByName => text().nullable()();
  IntColumn get updatedAt => integer().nullable()();

  TextColumn get syncStatus =>
      text().withDefault(const Constant('pending'))();

  IntColumn get syncAttempts =>
      integer().withDefault(const Constant(0))();

  TextColumn get syncError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [LocalReports])
class AppDatabase extends _$AppDatabase {
  AppDatabase()
      : super(
          driftDatabase(
            name: 'quickfix_local_database',
            web: DriftWebOptions(
              sqlite3Wasm: Uri.parse('sqlite3.wasm'),
              driftWorker: Uri.parse('drift_worker.js'),
            ),
          ),
        );

  @override
  int get schemaVersion => 1;

  Future<int> insertReport(LocalReportsCompanion report) {
    return into(localReports).insert(report);
  }

  Future<List<LocalReportRow>> getAllReports() {
    return select(localReports).get();
  }

  Stream<List<LocalReportRow>> watchMyReports(String studentId) {
    return (select(localReports)
          ..where((report) => report.reporterId.equals(studentId))
          ..orderBy([
            (report) => OrderingTerm.desc(report.submittedAt),
          ]))
        .watch();
  }

  Future<LocalReportRow?> getReportById(String reportId) {
    return (select(localReports)
          ..where((report) => report.id.equals(reportId)))
        .getSingleOrNull();
  }

  Future<List<LocalReportRow>> getPendingReports(String studentId) {
    return (select(localReports)
          ..where(
            (report) =>
                report.reporterId.equals(studentId) &
                report.syncStatus.equals('pending'),
          )
          ..orderBy([
            (report) => OrderingTerm.asc(report.submittedAt),
          ]))
        .get();
  }

  Future<bool> updateReport(LocalReportRow report) {
    return update(localReports).replace(report);
  }

  Future<void> markReportSyncing(String reportId) async {
    await (update(localReports)
          ..where((report) => report.id.equals(reportId)))
        .write(
      const LocalReportsCompanion(
        syncStatus: Value('syncing'),
        syncError: Value(null),
      ),
    );
  }

  Future<void> markReportSynced(String reportId) async {
    await (update(localReports)
          ..where((report) => report.id.equals(reportId)))
        .write(
      const LocalReportsCompanion(
        syncStatus: Value('synced'),
        syncError: Value(null),
      ),
    );
  }

  Future<void> resetInterruptedSyncs(String studentId) async {
    await (update(localReports)
          ..where(
            (report) =>
                report.reporterId.equals(studentId) &
                report.syncStatus.equals('syncing'),
          ))
        .write(
      const LocalReportsCompanion(
        syncStatus: Value('pending'),
      ),
    );
  }

  Future<void> recordSyncFailure(
    String reportId,
    String error,
  ) async {
    final existing = await getReportById(reportId);

    if (existing == null) return;

    await (update(localReports)
          ..where((report) => report.id.equals(reportId)))
        .write(
      LocalReportsCompanion(
        syncStatus: const Value('pending'),
        syncAttempts: Value(existing.syncAttempts + 1),
        syncError: Value(error),
      ),
    );
  }

  Future<int> deleteReport(String reportId) {
    return (delete(localReports)
          ..where((report) => report.id.equals(reportId)))
        .go();
  }
}