import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/report.dart';
import '../models/report_status.dart';
import '../models/user_role.dart';
import '../services/activity_logger.dart';
import 'auth_repository.dart';
import 'firestore_mappers.dart';
import 'report_repository.dart';
import 'staff_report_repository.dart';

class FirestoreReportRepository
    implements ReportRepository, StaffReportRepository {
  FirestoreReportRepository(this._auth, {FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final AuthRepository _auth;
  final FirebaseFirestore _db;
  final Random _random = Random.secure();

  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');

  String _newReportNumber() {
    final chars = List.generate(
      6,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    );
    return 'QF-${chars.join()}';
  }

  @override
  Stream<List<Report>> watchMyReports() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream<List<Report>>.value(const <Report>[]);
    }

    return _reports
        .where('reporterId', isEqualTo: user.id)
        .snapshots()
        .map(_toList);
  }

  @override
  Stream<List<Report>> watchAllReports() {
    final user = _auth.currentUser;

    if (user == null || user.role != UserRole.staff) {
      return Stream<List<Report>>.value(const <Report>[]);
    }

    return _reports.snapshots().map(_toList);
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
    final user = _auth.currentUser;

    if (user == null || user.role != UserRole.student) {
      throw StateError('Only signed-in students can submit reports.');
    }

    final reportNumber = _newReportNumber();

    await _reports.doc(reportNumber).set({
      'reporterId': user.id,
      'reporterName': reporterName,
      'reporterEmail': user.email,
      'title': title,
      'description': description,
      'category': category,
      'location': location,
      'status': ReportStatus.submitted.name,
      'photoPath': photoPath,
      'submittedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    ActivityLogger.instance.log(
      'report_submitted',
      role: user.role.name,
      details: {
        'reportId': reportNumber,
        'category': category,
        'location': location,
        'hasPhoto': photoPath != null,
      },
    );

    return Report(
      id: reportNumber,
      reporterId: user.id,
      reporterName: reporterName,
      title: title,
      description: description,
      category: category,
      location: location,
      status: ReportStatus.submitted,
      submittedAt: DateTime.now(),
      photoPath: photoPath,
    );
  }

  Future<void> syncReport(Report report) async {
    final user = _auth.currentUser;

    if (user == null || user.role != UserRole.student) {
      throw StateError('A signed-in student is required to sync reports.');
    }

    if (user.id != report.reporterId) {
      throw StateError('The report does not belong to the signed-in student.');
    }

    final ref = _reports.doc(report.id);

    final created = await _db.runTransaction<bool>((transaction) async {
      final existing = await transaction.get(ref);

      if (existing.exists) {
        final existingReporterId =
            existing.data()?['reporterId'] as String?;

        if (existingReporterId != report.reporterId) {
          throw StateError(
            'A report with this ID already belongs to another user.',
          );
        }

        return false;
      }

      transaction.set(ref, {
        'reporterId': report.reporterId,
        'reporterName': report.reporterName,
        'reporterEmail': user.email,
        'title': report.title,
        'description': report.description,
        'category': report.category,
        'location': report.location,
        'status': report.status.name,
        'photoPath': report.photoPath,
        'submittedAt': Timestamp.fromDate(report.submittedAt),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return true;
    });

    if (created) {
      ActivityLogger.instance.log(
        'report_submitted',
        role: user.role.name,
        details: {
          'reportId': report.id,
          'category': report.category,
          'location': report.location,
          'hasPhoto': report.photoPath != null,
        },
      );
    }

    debugPrint(
      'Report sync completed: ${report.id}, created: $created',
    );
  }

  @override
  Future<Report> updateStatus({
    required String reportId,
    required ReportStatus status,
    required String note,
    required String updatedByName,
    String? proofPhotoPath,
  }) async {
    final user = _auth.currentUser;

    if (user == null || user.role != UserRole.staff) {
      throw StateError('Only staff can update a report status.');
    }

    final ref = _reports.doc(reportId);
    final before = await ref.get();

    if (!before.exists) {
      throw StateError('Report not found.');
    }

    final previous =
        reportStatusFromString(before.data()?['status'] as String?);

    await ref.update({
      'status': status.name,
      'statusNote': note,
      'updatedByName': updatedByName,
      'updatedAt': FieldValue.serverTimestamp(),
      if (proofPhotoPath != null) 'proofPhotoPath': proofPhotoPath,
    });

    ActivityLogger.instance.log(
      'report_status_updated',
      role: user.role.name,
      details: {
        'reportId': reportId,
        'from': previous.name,
        'to': status.name,
        'hasProof': proofPhotoPath != null,
      },
    );

    final after = await ref.get();
    return _fromDoc(after);
  }

  List<Report> _toList(QuerySnapshot<Map<String, dynamic>> snap) {
    final items = snap.docs.map(_fromDoc).toList();
    items.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return items;
  }

  Report _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};

    return Report(
      id: doc.id,
      reporterId: (d['reporterId'] as String?) ?? '',
      reporterName: (d['reporterName'] as String?) ?? '',
      title: (d['title'] as String?) ?? 'Untitled report',
      description: (d['description'] as String?) ?? '',
      category: (d['category'] as String?) ?? '',
      location: (d['location'] as String?) ?? '',
      status: reportStatusFromString(d['status'] as String?),
      submittedAt: dateFromField(d['submittedAt']) ?? DateTime.now(),
      photoPath: d['photoPath'] as String?,
      statusNote: d['statusNote'] as String?,
      proofPhotoPath: d['proofPhotoPath'] as String?,
      updatedByName: d['updatedByName'] as String?,
      updatedAt: dateFromField(d['updatedAt']),
    );
  }
}
