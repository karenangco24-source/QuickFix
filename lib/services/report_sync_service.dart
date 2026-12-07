import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/auth_user.dart';
import '../models/user_role.dart';
import '../repositories/auth_repository.dart';
import '../repositories/firestore_report_repository.dart';
import '../repositories/local_report_repository.dart';
import 'connectivity_service.dart';

class ReportSyncService {
  ReportSyncService({
    required AuthRepository auth,
    required LocalReportRepository localReports,
    required FirestoreReportRepository cloudReports,
    required ConnectivityService connectivity,
  })  : _auth = auth,
        _localReports = localReports,
        _cloudReports = cloudReports,
        _connectivity = connectivity;

  final AuthRepository _auth;
  final LocalReportRepository _localReports;
  final FirestoreReportRepository _cloudReports;
  final ConnectivityService _connectivity;

  StreamSubscription<AuthUser?>? _authSubscription;
  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<List<dynamic>>? _pendingSubscription;

  Timer? _retryTimer;

  bool _isSyncing = false;
  bool _initialized = false;

  String? _activeUserId;

  static const Duration _retryInterval = Duration(seconds: 15);

  Future<void> initialize() async {
    if (_initialized) return;

    _initialized = true;

    debugPrint('Initializing report synchronization...');

    await _connectivity.initialize();

    _connectivitySubscription =
        _connectivity.onConnectivityChanged.listen((connected) {
      if (connected) {
        debugPrint('Connection restored. Checking pending reports...');

        unawaited(syncPendingReports());
      }
    });

    _authSubscription = _auth.authStateChanges().listen(
      (user) {
        unawaited(_handleAuthChange(user));
      },
      onError: (Object error) {
        debugPrint('Authentication listener error: $error');
      },
    );

    final currentUser = _auth.currentUser;

    if (currentUser != null) {
      await _handleAuthChange(currentUser);
    }

    _retryTimer = Timer.periodic(
      _retryInterval,
      (_) {
        unawaited(_checkAndSync());
      },
    );

    debugPrint('Report synchronization initialized.');
  }

  Future<void> _handleAuthChange(AuthUser? user) async {
    final newUserId = user?.id;

    if (_activeUserId == newUserId) return;

    _activeUserId = newUserId;

    await _pendingSubscription?.cancel();
    _pendingSubscription = null;

    if (user == null || user.role != UserRole.student) {
      debugPrint('No authenticated student. Sync listener stopped.');
      return;
    }

    debugPrint('Preparing synchronization for student: ${user.id}');

    await _localReports.resetInterruptedSyncs();

    _pendingSubscription = _localReports.watchMyReports().listen(
      (reports) {
        final hasPendingReports = reports.any(
          (report) => report.syncStatus == 'pending',
        );

        if (hasPendingReports) {
          debugPrint('Pending local reports detected.');

          unawaited(syncPendingReports());
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Local report listener error: $error');
        debugPrintStack(stackTrace: stackTrace);
      },
    );

    await _checkAndSync();
  }

  Future<void> _checkAndSync() async {
    if (_auth.currentUser?.role != UserRole.student) return;

    final connected = await _connectivity.refresh();

    if (!connected) {
      debugPrint('Still offline. Reports remain pending.');
      return;
    }

    await syncPendingReports();
  }

  Future<void> syncPendingReports() async {
    if (_isSyncing) {
      debugPrint('Synchronization already running.');
      return;
    }

    final user = _auth.currentUser;

    if (user == null || user.role != UserRole.student) {
      return;
    }

    if (_connectivity.isConnected != true) {
      debugPrint('Offline. Skipping synchronization.');
      return;
    }

    _isSyncing = true;

    final attemptedIds = <String>{};

    debugPrint('Starting report synchronization...');

    try {
      while (_connectivity.isConnected == true) {
        final pendingReports = await _localReports.getPendingReports();

        final nextReports = pendingReports
            .where((report) => !attemptedIds.contains(report.id))
            .toList();

        if (nextReports.isEmpty) break;

        for (final report in nextReports) {
          if (_connectivity.isConnected != true) break;

          attemptedIds.add(report.id);

          try {
            debugPrint('Uploading report: ${report.id}');

            await _localReports.markReportSyncing(report.id);

            await _cloudReports.syncReport(report);

            await _localReports.markReportSynced(report.id);

            debugPrint(
              'SUCCESS: Report ${report.id} synchronized.',
            );
          } catch (error, stackTrace) {
            debugPrint(
              'FAILED: Could not synchronize ${report.id}.',
            );

            debugPrint('Error: $error');
            debugPrintStack(stackTrace: stackTrace);

            try {
              await _localReports.recordSyncFailure(
                report.id,
                error.toString(),
              );
            } catch (recordError, recordStackTrace) {
              debugPrint(
                'Could not update local sync failure: $recordError',
              );

              debugPrintStack(stackTrace: recordStackTrace);
            }

            if (_connectivity.isConnected != true) {
              break;
            }
          }
        }
      }

      debugPrint('Synchronization process completed.');
    } catch (error, stackTrace) {
      debugPrint('Synchronization error: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> retryPendingReports() async {
    debugPrint('Manual synchronization requested.');

    await _checkAndSync();
  }

  Future<void> dispose() async {
    _retryTimer?.cancel();

    await _authSubscription?.cancel();
    await _connectivitySubscription?.cancel();
    await _pendingSubscription?.cancel();

    await _connectivity.dispose();

    _initialized = false;
  }
}
