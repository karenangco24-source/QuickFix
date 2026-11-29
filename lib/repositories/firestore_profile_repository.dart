import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';
import '../models/user_role.dart';
import '../services/activity_logger.dart';
import 'auth_repository.dart';
import 'firestore_mappers.dart';
import 'profile_repository.dart';

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository(this._auth, {FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final AuthRepository _auth;
  final FirebaseFirestore _db;

  @override
  Future<UserProfile> getProfile() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No signed-in user.');
    final snap = await _db.collection('users').doc(user.id).get();
    final data = snap.data();
    if (data == null) return user.initialProfile;
    return userProfileFromMap(data, fallbackEmail: user.email);
  }

  @override
  Stream<UserProfile?> watchProfile() {
    final user = _auth.currentUser;
    if (user == null) return Stream<UserProfile?>.value(null);
    return _db
        .collection('users')
        .doc(user.id)
        .snapshots()
        .map<UserProfile?>((snap) {
      final data = snap.data();
      if (data == null) return user.initialProfile;
      return userProfileFromMap(data, fallbackEmail: user.email);
    }).handleError((_) {});
  }

  /// The email is the login email, so it is never changed here.
  /// Students keep only student fields; staff keep only staff fields.
  @override
  Future<void> saveProfile(UserProfile profile) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No signed-in user.');
    final isStaff = profile.role == UserRole.staff;

    await _db.collection('users').doc(user.id).set({
      'fullName': profile.fullName,
      'phone': profile.phone,
      if (isStaff) ...{
        'employeeId': profile.employeeId,
        'department': profile.department,
        'studentId': FieldValue.delete(),
        'course': FieldValue.delete(),
      } else ...{
        'studentId': profile.studentId,
        'course': profile.course,
        'employeeId': FieldValue.delete(),
        'department': FieldValue.delete(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    ActivityLogger.instance.log('profile_updated', role: user.role.name);
  }
}