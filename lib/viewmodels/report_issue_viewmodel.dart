import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/notification_type.dart';
import '../models/report.dart';
import '../repositories/notification_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/report_repository.dart';

class ReportIssueViewModel extends ChangeNotifier {
  ReportIssueViewModel({
    required ReportRepository reportRepository,
    required NotificationRepository notificationRepository,
    required ProfileRepository profileRepository,
  })  : _reportRepository = reportRepository,
        _notificationRepository = notificationRepository,
        _profileRepository = profileRepository;

  final ReportRepository _reportRepository;
  final NotificationRepository _notificationRepository;
  final ProfileRepository _profileRepository;

  static const List<String> issueTypes = [
    'Damaged pavement',
    'Broken equipment',
    'Electrical issue',
    'Plumbing issue',
    'Lighting issue',
    'Other',
  ];

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  Future<Report?> submit({
    required String title,
    required String description,
    required String category,
    required String location,
    String? photoPath,
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    notifyListeners();

    try {
      final profile = await _profileRepository.getProfile();

      final report = await _reportRepository.submitReport(
        reporterName: profile.fullName,
        title: title,
        description: description,
        category: category,
        location: location,
        photoPath: photoPath,
      );

      unawaited(_sendNotifications(report, profile.fullName));

      return report;
    } catch (error) {
      debugPrint('Report submission failed: $error');
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> _sendNotifications(
    Report report,
    String reporterName,
  ) async {
    try {
      await _notificationRepository.addNotification(
        userId: report.reporterId,
        type: NotificationType.reportReceived,
        title: 'Report submitted',
        message:
            'Your report "${report.title}" has been submitted. The campus team will review it soon.',
        reportId: report.id,
        status: report.status,
      );
    } catch (error) {
      debugPrint('Student notification failed: $error');
    }

    try {
      await _notificationRepository.addNotification(
        userId: report.reporterId,
        type: NotificationType.newReport,
        title: 'New report submitted',
        message:
            '$reporterName reported "${report.title}" at ${report.location}.',
        reportId: report.id,
        status: report.status,
      );
    } catch (error) {
      debugPrint('Staff notification failed: $error');
    }
  }
}
