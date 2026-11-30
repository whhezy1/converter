/// Riverpod controller for rate state and connectivity-driven refreshes.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/connectivity.dart';
import '../data/rates_repository.dart';

class RatesController extends Notifier<RatesSnapshot> {
  bool _initialized = false;
  bool _refreshing = false;
  StreamSubscription<bool>? _subscription;

  @override
  RatesSnapshot build() {
    ref.onDispose(() => _subscription?.cancel());
    return RatesSnapshot.boot();
  }

  /// Called once by the converter screen. Safe to call more than once.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final connectivity = ref.read(connectivityServiceProvider);
    final online = await connectivity.isOnline();
    if (!ref.mounted) return;
    state = state.copyWith(online: online);

    final loaded = await ref.read(ratesRepositoryProvider).load();
    if (!ref.mounted) return;
    state = loaded.copyWith(online: online);

    await refresh();
    _subscribeToConnectivity();
  }

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    if (ref.mounted) state = state.copyWith(refreshing: true);

    try {
      final online = await ref.read(connectivityServiceProvider).isOnline();
      final next = await ref.read(ratesRepositoryProvider).refresh(online: online);
      if (ref.mounted) state = next.copyWith(refreshing: false, online: online);
    } catch (_) {
      if (ref.mounted) state = state.copyWith(refreshing: false);
    } finally {
      _refreshing = false;
    }
  }

  void _subscribeToConnectivity() {
    _subscription?.cancel();
    _subscription = ref.read(connectivityServiceProvider).watchOnline().listen((online) {
      if (!ref.mounted) return;
      state = state.copyWith(online: online);
      if (online) unawaited(refresh());
    });
  }
}

final ratesControllerProvider =
    NotifierProvider<RatesController, RatesSnapshot>(RatesController.new);
