import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuth, FirebaseAuthException, User;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;

import '../models/auth_user.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';
import '../services/activity_logger.dart';
import 'auth_repository.dart';
import 'firestore_mappers.dart';

/// Real login using Firebase Authentication. The person's profile and role
/// live in Firestore at users/{uid}.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  AuthUser? _user;

  /// True while signIn/signUp run, so the Firebase listener doesn't race them.
  bool _manual = false;

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  /// Call once at startup (before runApp). Restores a saved login, if any.
  Future<void> init() async {
    final firstEvent = Completer<void>();
    _auth.authStateChanges().listen((fbUser) async {
      if (_manual) return;
      try {
        _user = fbUser == null ? null : await _loadAuthUser(fbUser);
      } catch (_) {
        _user = null;
      }
      _controller.add(_user);
      if (!firstEvent.isCompleted) firstEvent.complete();
    });
    await firstEvent.future
        .timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _manual = true;
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = cred.user!;

      AuthUser user;
      try {
        user = await _loadAuthUser(fbUser);
      } catch (_) {
        await _auth.signOut();
        throw const AuthException(
          'Could not load your profile. Please try again.',
        );
      }

      _user = user;
      _controller.add(user);

      unawaited(ActivityLogger.instance.log('login', role: user.role.name));
      unawaited(
        _db
            .collection('users')
            .doc(fbUser.uid)
            .set({'lastLoginAt': FieldValue.serverTimestamp()},
                SetOptions(merge: true))
            .catchError((_) {}),
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendly(e));
    } finally {
      _manual = false;
    }
  }

  @override
  Future<void> signUp({
    required UserProfile profile,
    required String password,
    String? staffAccessCode,
  }) async {
    _manual = true;
    try {
      final email = profile.email.trim();
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final fbUser = cred.user!;
      final isStaff = profile.role == UserRole.staff;

      // Only save the fields that belong to this kind of account.
      final data = <String, dynamic>{
        'fullName': profile.fullName,
        'email': email,
        'role': profile.role.name,
        'phone': profile.phone,
        if (isStaff) ...{
          'employeeId': profile.employeeId,
          'department': profile.department,
          // The security rules compare this with config/staffAccess.
          'staffCode': (staffAccessCode ?? '').trim(),
        } else ...{
          'studentId': profile.studentId,
          'course': profile.course,
        },
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      };

      final userDoc = _db.collection('users').doc(fbUser.uid);
      try {
        await userDoc.set(data);
      } on FirebaseException catch (e) {
        await _rollback(fbUser);
        throw AuthException(_profileSaveError(e, isStaff));
      } catch (_) {
        await _rollback(fbUser);
        throw const AuthException(
          'Could not create your account. Please try again.',
        );
      }

      // The code is no longer needed once the rules accepted it.
      if (isStaff) {
        unawaited(
          userDoc
              .update({'staffCode': FieldValue.delete()}).catchError((_) {}),
        );
      }

      final user = AuthUser(
        id: fbUser.uid,
        email: email,
        initialProfile: profile.copyWith(email: email),
      );
      _user = user;
      _controller.add(user);

      unawaited(ActivityLogger.instance.log(
        'sign_up',
        role: profile.role.name,
        details: {'role': profile.role.name},
      ));
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendly(e));
    } finally {
      _manual = false;
    }
  }

  @override
  Future<void> signOut() async {
    final user = _user;
    if (user != null) {
      // Log first: logging needs the person to still be signed in.
      await ActivityLogger.instance
          .log('logout', role: user.role.name)
          .timeout(const Duration(seconds: 3), onTimeout: () {});
    }
    // Tell the app first so screens stop listening before Firebase signs out.
    _user = null;
    _controller.add(null);
    await _auth.signOut();
  }

  /// Removes a login whose profile could not be saved.
  Future<void> _rollback(User fbUser) async {
    try {
      await fbUser.delete();
    } catch (_) {}
  }

  Future<AuthUser> _loadAuthUser(User fbUser) async {
    final ref = _db.collection('users').doc(fbUser.uid);
    // Right after sign-up the profile may take a moment to appear.
    for (var attempt = 0; attempt < 4; attempt++) {
      final snap = await ref.get();
      final data = snap.data();
      if (snap.exists && data != null) {
        final email = fbUser.email ?? '';
        return AuthUser(
          id: fbUser.uid,
          email: email,
          initialProfile: userProfileFromMap(data, fallbackEmail: email),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    throw StateError('Profile document missing.');
  }

  static String _profileSaveError(FirebaseException e, bool isStaff) {
    switch (e.code) {
      case 'permission-denied':
        return isStaff
            ? 'The staff access code was rejected. Check the code, and make sure the Firestore rules are published.'
            : 'Firestore blocked saving your profile. Make sure the Firestore rules are published.';
      case 'unavailable':
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      default:
        return 'Could not save your profile (${e.code}). Please try again.';
    }
  }

  static String _friendly(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a bit and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not turned on in Firebase Authentication.';
      default:
        return 'Something went wrong (${e.code}). Please try again.';
    }
  }
}