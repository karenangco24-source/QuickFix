import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_notification.dart';
import '../models/auth_user.dart';
import '../models/notification_type.dart';
import '../models/report_status.dart';
import '../models/user_role.dart';
import '../services/activity_logger.dart';
import 'auth_repository.dart';
import 'firestore_mappers.dart';
import 'notification_preferences_repository.dart';
import 'notification_repository.dart';

/// Two kinds of notification documents live in `notifications`:
///  - STUDENT ones (reportReceived, statusUpdate, issueResolved): have a
///    `userId` and `isRead`.
///  - STAFF ones (newReport): have `audience: 'staff'` and a `readBy` list,
///    so every staff member has their own read state.
/// Each person's on/off settings live in `notification_prefs/{uid}`.
class FirestoreNotificationRepository
    implements NotificationRepository, NotificationPreferencesRepository {
  FirestoreNotificationRepository(this._auth, {FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final AuthRepository _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection('notifications');

  DocumentReference<Map<String, dynamic>> _prefsDoc(String uid) =>
      _db.collection('notification_prefs').doc(uid);

  AuthUser _requireUser() {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No signed-in user.');
    return user;
  }

  @override
  Stream<List<AppNotification>> watchNotifications() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream<List<AppNotification>>.value(const <AppNotification>[]);
    }
    final isStaff = user.role == UserRole.staff;
    final query = isStaff
        ? _notifications.where('audience', isEqualTo: 'staff')
        : _notifications.where('userId', isEqualTo: user.id);

    return query.snapshots().map((snap) {
      final items = snap.docs.map((doc) => _fromDoc(doc, user.id)).toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    }).handleError((_) {});
  }

  @override
  Future<void> addNotification({
    required String userId,
    required NotificationType type,
    required String title,
    required String message,
    required String reportId,
    ReportStatus? status,
  }) async {
    // "New Report" goes to ALL staff.
    if (type == NotificationType.newReport) {
      await _notifications.add({
        'audience': 'staff',
        'type': type.name,
        'title': title,
        'message': message,
        'reportId': reportId,
        'status': status?.name,
        'readBy': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    // Student notifications respect the person's on/off settings.
    try {
      final prefs = await _prefsDoc(userId).get();
      if (prefs.data()?[type.name] == false) return;
    } catch (_) {}

    await _notifications.add({
      'userId': userId,
      'type': type.name,
      'title': title,
      'message': message,
      'reportId': reportId,
      'status': status?.name,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> markAsRead(String id) async {
    final user = _requireUser();
    if (user.role == UserRole.staff) {
      await _notifications.doc(id).update({
        'readBy': FieldValue.arrayUnion([user.id]),
      });
    } else {
      await _notifications.doc(id).update({'isRead': true});
    }
  }

  @override
  Future<void> markAllAsRead() async {
    final user = _requireUser();
    final isStaff = user.role == UserRole.staff;
    final snap = await (isStaff
            ? _notifications.where('audience', isEqualTo: 'staff')
            : _notifications.where('userId', isEqualTo: user.id))
        .get();

    final batch = _db.batch();
    var count = 0;
    for (final doc in snap.docs) {
      if (_isReadBy(doc.data(), user.id)) continue;
      if (isStaff) {
        batch.update(doc.reference, {
          'readBy': FieldValue.arrayUnion([user.id]),
        });
      } else {
        batch.update(doc.reference, {'isRead': true});
      }
      count++;
    }
    if (count > 0) await batch.commit();
  }

  @override
  Future<Map<NotificationType, bool>> getPreferences() async {
    final user = _requireUser();
    final snap = await _prefsDoc(user.id).get();
    final data = snap.data() ?? <String, dynamic>{};
    return {
      for (final type in NotificationType.values) type: data[type.name] != false,
    };
  }

  @override
  Future<void> setEnabled(NotificationType type, bool enabled) async {
    final user = _requireUser();
    await _prefsDoc(user.id).set({type.name: enabled}, SetOptions(merge: true));
    ActivityLogger.instance.log(
      'notification_pref_changed',
      role: user.role.name,
      details: {'type': type.name, 'enabled': enabled},
    );
  }

  bool _isReadBy(Map<String, dynamic> d, String uid) {
    if (d['audience'] == 'staff') {
      final readBy = d['readBy'];
      return readBy is List && readBy.contains(uid);
    }
    return d['isRead'] == true;
  }

  AppNotification _fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String uid,
  ) {
    final d = doc.data() ?? <String, dynamic>{};
    final type = notificationTypeFromString(d['type'] as String?);
    final statusText = d['status'] as String?;

    var title = (d['title'] as String?) ?? '';
    var message = (d['message'] as String?) ?? '';

    // Older notifications were saved with "received" wording. Students are the
    // ones who SUBMIT a report (staff receive it), so always show "submitted".
    if (type == NotificationType.reportReceived) {
      title = 'Report submitted';
      message = message
          .replaceFirst('We received your report', 'Your report')
          .replaceFirst(
            '". The campus team',
            '" has been submitted. The campus team',
          );
    }

    return AppNotification(
      id: doc.id,
      type: type,
      title: title,
      message: message,
      reportId: (d['reportId'] as String?) ?? '',
      createdAt: dateFromField(d['createdAt']) ?? DateTime.now(),
      status: statusText == null ? null : reportStatusFromString(statusText),
      isRead: _isReadBy(d, uid),
    );
  }
}