import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Writes one document to `activity_logs` for each important action.
/// It never throws, so a logging problem can't break the app.
class ActivityLogger {
  ActivityLogger._();
  static final ActivityLogger instance = ActivityLogger._();

  Future<void> log(
    String action, {
    Map<String, dynamic>? details,
    String? role,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('activity_logs').add({
        'userId': user.uid,
        'email': user.email,
        'role': role,
        'action': action,
        'details': details ?? <String, dynamic>{},
        'platform': defaultTargetPlatform.name,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('ActivityLogger failed for "$action": $e');
    }
  }
}