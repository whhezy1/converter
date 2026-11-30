/// Connectivity abstraction used by the rates controller.
///
/// Kept behind an interface so widget tests can inject deterministic values
/// instead of relying on platform channels.
library;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class ConnectivityService {
  Future<bool> isOnline();
  Stream<bool> watchOnline();
}

bool hasConnection(List<ConnectivityResult> results) =>
    results.isNotEmpty && results.any((r) => r != ConnectivityResult.none);

class PluginConnectivityService implements ConnectivityService {
  PluginConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isOnline() async {
    try {
      return hasConnection(await _connectivity.checkConnectivity());
    } catch (_) {
      return true;
    }
  }

  @override
  Stream<bool> watchOnline() {
    try {
      return _connectivity.onConnectivityChanged.map(hasConnection);
    } catch (_) {
      return const Stream<bool>.empty();
    }
  }
}

final connectivityServiceProvider = Provider<ConnectivityService>(
  (ref) => PluginConnectivityService(),
);
