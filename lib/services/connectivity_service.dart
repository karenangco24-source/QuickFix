import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  final StreamController<bool> _controller =
      StreamController<bool>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool? _isConnected;
  bool _initialized = false;

  bool? get isConnected => _isConnected;

  Stream<bool> get onConnectivityChanged => _controller.stream;

  Future<void> initialize() async {
    if (_initialized) return;

    _initialized = true;

    _subscription = _connectivity.onConnectivityChanged.listen(
      _updateConnectionStatus,
      onError: (Object error) {
        debugPrint('Connectivity listener error: $error');
      },
    );

    await refresh();
  }

  Future<bool> refresh() async {
    try {
      final results = await _connectivity.checkConnectivity();

      _updateConnectionStatus(results);

      return _isConnected ?? false;
    } catch (error) {
      debugPrint('Connectivity check failed: $error');
      return false;
    }
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    final connected = results.any(
      (result) => result != ConnectivityResult.none,
    );

    if (_isConnected == connected) return;

    _isConnected = connected;

    if (!_controller.isClosed) {
      _controller.add(connected);
    }

    debugPrint(
      'Network status changed: ${connected ? "ONLINE" : "OFFLINE"}',
    );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _controller.close();
  }
}
