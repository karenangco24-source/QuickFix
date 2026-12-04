import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/notification_type.dart';
import '../models/report_status.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';

/// Enums are stored as text (their Dart names), e.g. "inProgress".
ReportStatus reportStatusFromString(String? value) {
  return ReportStatus.values.firstWhere(
    (s) => s.name == value,
    orElse: () => ReportStatus.submitted,
  );
}

NotificationType notificationTypeFromString(String? value) {
  return NotificationType.values.firstWhere(
    (t) => t.name == value,
    orElse: () => NotificationType.statusUpdate,
  );
}

UserRole userRoleFromString(String? value) {
  return UserRole.values.firstWhere(
    (r) => r.name == value,
    orElse: () => UserRole.student,
  );
}

DateTime? dateFromField(Object? value) {
  return value is Timestamp ? value.toDate() : null;
}

UserProfile userProfileFromMap(
  Map<String, dynamic> d, {
  String fallbackEmail = '',
}) {
  return UserProfile(
    fullName: (d['fullName'] as String?) ?? '',
    email: (d['email'] as String?) ?? fallbackEmail,
    role: userRoleFromString(d['role'] as String?),
    studentId: (d['studentId'] as String?) ?? '',
    course: (d['course'] as String?) ?? '',
    employeeId: (d['employeeId'] as String?) ?? '',
    department: (d['department'] as String?) ?? '',
    phone: (d['phone'] as String?) ?? '',
  );
}