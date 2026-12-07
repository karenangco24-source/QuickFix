import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../models/report.dart';
import '../models/report_status.dart';
import 'report_repository.dart';

class LocalReportRepository implements ReportRepository {
  LocalReportRepository({
    required AppDatabase database,
    required String Function() currentUserId,
  })  : _database = database,
        _currentUserId = currentUserId;

  final AppDatabase _database;
  final String Function() _currentUserId;

  @override
  Stream<List<Report>> watchMyReports() {
    return _database
        .watchMyReports(_currentUserId())
        .map((rows) => rows.map(_toReport).toList());
  }

  @override
  Future<Report> submitReport({
    required String reporterName,
    required String title,
    required String description,
    required String category,
    required String location,
    String? photoPath,
  }) async {
    final userId = _currentUserId();

    if (userId.isEmpty) {
      throw StateError('A signed-in student is required.');
    }

    final report = Report(
      id: 'QF-${DateTime.now().microsecondsSinceEpoch}',
      reporterId: userId,
      reporterName: reporterName,
      title: title,
      description: description,
      category: category,
      location: location,
      status: ReportStatus.submitted,
      submittedAt: DateTime.now(),
      photoPath: photoPath,
      syncStatus: 'pending',
    );

    await _database.insertReport(_toCompanion(report));

    return report;
  }

  Future<List<Report>> getAllReports() async {
    final rows = await _database.getAllReports();
    return rows.map(_toReport).toList();
  }

  Future<Report?> getReportById(String reportId) async {
    final row = await _database.getReportById(reportId);

    return row == null ? null : _toReport(row);
  }

  Future<bool> updateLocalReport(Report report) async {
    final existing = await _database.getReportById(report.id);

    if (existing == null) return false;

    final updated = existing.copyWith(
      reporterName: report.reporterName,
      title: report.title,
      description: report.description,
      category: report.category,
      location: report.location,
      status: report.status.name,
      photoPath: Value(report.photoPath),
      statusNote: Value(report.statusNote),
      proofPhotoPath: Value(report.proofPhotoPath),
      updatedByName: Value(report.updatedByName),
      updatedAt: Value(report.updatedAt?.millisecondsSinceEpoch),
    );

    return _database.updateReport(updated);
  }

  Future<int> deleteLocalReport(String reportId) {
    return _database.deleteReport(reportId);
  }

  Future<List<Report>> getPendingReports() async {
    final rows = await _database.getPendingReports(_currentUserId());

    return rows.map(_toReport).toList();
  }

  Future<void> markReportSyncing(String reportId) {
    return _database.markReportSyncing(reportId);
  }

  Future<void> markReportSynced(String reportId) {
    return _database.markReportSynced(reportId);
  }

  Future<void> resetInterruptedSyncs() {
    final userId = _currentUserId();

    if (userId.isEmpty) return Future.value();

    return _database.resetInterruptedSyncs(userId);
  }

  Future<void> recordSyncFailure(
    String reportId,
    String error,
  ) {
    return _database.recordSyncFailure(reportId, error);
  }

  Report _toReport(LocalReportRow row) {
    return Report(
      id: row.id,
      reporterId: row.reporterId,
      reporterName: row.reporterName,
      title: row.title,
      description: row.description,
      category: row.category,
      location: row.location,
      status: ReportStatus.values.byName(row.status),
      submittedAt: DateTime.fromMillisecondsSinceEpoch(
        row.submittedAt,
      ),
      photoPath: row.photoPath,
      statusNote: row.statusNote,
      proofPhotoPath: row.proofPhotoPath,
      updatedByName: row.updatedByName,
      updatedAt: row.updatedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.updatedAt!),
      syncStatus: row.syncStatus,
    );
  }

  LocalReportsCompanion _toCompanion(Report report) {
    return LocalReportsCompanion.insert(
      id: report.id,
      reporterId: report.reporterId,
      reporterName: report.reporterName,
      title: report.title,
      description: report.description,
      category: report.category,
      location: report.location,
      status: report.status.name,
      submittedAt: report.submittedAt.millisecondsSinceEpoch,
      photoPath: Value(report.photoPath),
      statusNote: Value(report.statusNote),
      proofPhotoPath: Value(report.proofPhotoPath),
      updatedByName: Value(report.updatedByName),
      updatedAt: Value(report.updatedAt?.millisecondsSinceEpoch),
      syncStatus: const Value('pending'),
    );
  }
}
