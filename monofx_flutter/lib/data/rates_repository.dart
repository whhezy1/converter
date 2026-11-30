/// Live/cached/off rate repository.
///
/// Ported from `src/hooks/useRates.ts`: live values win, cached values are the
/// fallback, and bundled reference rates fill every gap so no currency ever
/// dead-ends.
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../core/currencies.dart';
import 'asset_rates.dart';
import 'storage.dart';

enum RateStatus { boot, live, cached, offline, fallback }

class RatesSnapshot {
  final Map<String, double> rates;
  final RateStatus status;
  final int? lastUpdated;
  final bool refreshing;
  final bool online;

  const RatesSnapshot({
    required this.rates,
    required this.status,
    this.lastUpdated,
    this.refreshing = false,
    this.online = true,
  });

  factory RatesSnapshot.boot() => RatesSnapshot(
        rates: fallbackRates,
        status: RateStatus.boot,
        lastUpdated: null,
      );

  RatesSnapshot copyWith({
    Map<String, double>? rates,
    RateStatus? status,
    int? lastUpdated,
    bool? refreshing,
    bool? online,
    bool clearLastUpdated = false,
  }) {
    return RatesSnapshot(
      rates: rates ?? this.rates,
      status: status ?? this.status,
      lastUpdated: clearLastUpdated ? null : lastUpdated ?? this.lastUpdated,
      refreshing: refreshing ?? this.refreshing,
      online: online ?? this.online,
    );
  }
}

class CachedRates {
  final Map<String, double> rates;
  final int time;

  const CachedRates({required this.rates, required this.time});
}

abstract class RatesCache {
  Future<CachedRates?> read();
  Future<void> write(CachedRates data);
}

class PreferencesRatesCache implements RatesCache {
  PreferencesRatesCache(this._storage);

  static const key = 'monofx:rates:v1';
  final JsonStorage _storage;

  @override
  Future<CachedRates?> read() async {
    final raw = await _storage.read(key);
    if (raw is! Map) return null;
    final timeValue = raw['time'];
    final ratesValue = raw['rates'];
    if (timeValue is! num || ratesValue is! Map) return null;

    final rates = <String, double>{};
    for (final entry in ratesValue.entries) {
      final value = entry.value;
      if (value is num && value.isFinite) {
        rates[entry.key.toString()] = value.toDouble();
      }
    }
    if (rates.isEmpty) return null;
    return CachedRates(rates: rates, time: timeValue.toInt());
  }

  @override
  Future<void> write(CachedRates data) async {
    await _storage.write(key, {
      'rates': data.rates,
      'time': data.time,
    });
  }
}

abstract class RatesRepository {
  Future<RatesSnapshot> load();
  Future<RatesSnapshot> refresh({required bool online});
}

class HttpRatesRepository implements RatesRepository {
  HttpRatesRepository({
    required this.cache,
    http.Client? client,
    AssetRatesSource? assetSource,
  })  : _client = client ?? http.Client(),
        _assetSource = assetSource ?? HttpAssetRatesSource(client: client);

  static const endpoint = 'https://open.er-api.com/v6/latest/USD';
  static const timeout = Duration(seconds: 8);

  final RatesCache cache;
  final http.Client _client;
  final AssetRatesSource _assetSource;

  RatesSnapshot _last = RatesSnapshot.boot();

  @override
  Future<RatesSnapshot> load() async {
    final cached = await cache.read();
    if (cached == null) {
      _last = RatesSnapshot.boot();
    } else {
      _last = RatesSnapshot(
        rates: {...fallbackRates, ...cached.rates},
        status: RateStatus.cached,
        lastUpdated: cached.time,
      );
    }
    return _last;
  }

  @override
  Future<RatesSnapshot> refresh({required bool online}) async {
    try {
      final response = await _client.get(Uri.parse(endpoint)).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError('HTTP ${response.statusCode}');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['result'] != 'success') {
        throw StateError('bad payload');
      }
      final payload = decoded['rates'];
      if (payload is! Map) throw StateError('missing rates');

      final live = <String, double>{};
      for (final entry in payload.entries) {
        final value = entry.value;
        if (value is num && value.isFinite) {
          live[entry.key.toString()] = value.toDouble();
        }
      }

      // Assets live on different APIs; keep fallback values if they fail.
      final assets = await _assetSource.fetch();
      final merged = {...fallbackRates, ...live, ...assets};
      final time = DateTime.now().millisecondsSinceEpoch;
      await cache.write(CachedRates(rates: merged, time: time));
      _last = RatesSnapshot(
        rates: merged,
        status: RateStatus.live,
        lastUpdated: time,
        online: online,
      );
      return _last;
    } catch (_) {
      _last = RatesSnapshot(
        rates: _last.lastUpdated == null ? fallbackRates : _last.rates,
        status: !online
            ? RateStatus.offline
            : _last.lastUpdated == null
                ? RateStatus.fallback
                : RateStatus.cached,
        lastUpdated: _last.lastUpdated,
        online: online,
      );
      return _last;
    }
  }
}

final ratesRepositoryProvider = Provider<RatesRepository>((ref) {
  final storage = ref.read(jsonStorageProvider);
  return HttpRatesRepository(cache: PreferencesRatesCache(storage));
});
