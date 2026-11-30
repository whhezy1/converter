/// BTC/ETH (CoinGecko) and gold/silver (gold-api.com) rates, USD base.
///
/// Failures are non-fatal: bundled reference values stay in place when an
/// endpoint is unreachable, so the converter never dead-ends.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

abstract class AssetRatesSource {
  Future<Map<String, double>> fetch();
}

class HttpAssetRatesSource implements AssetRatesSource {
  HttpAssetRatesSource({http.Client? client})
      : _client = client ?? http.Client();

  static final cryptoEndpoint = Uri.parse(
    'https://api.coingecko.com/api/v3/simple/price'
    '?ids=bitcoin,ethereum&vs_currencies=usd',
  );
  static const metalHost = 'https://api.gold-api.com/price/';
  static const timeout = Duration(seconds: 6);

  final http.Client _client;

  @override
  Future<Map<String, double>> fetch() async {
    final rates = <String, double>{};
    await _fetchCrypto(rates);
    await _fetchMetals(rates);
    return rates;
  }

  Future<void> _fetchCrypto(Map<String, double> out) async {
    try {
      final response = await _client.get(cryptoEndpoint).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return;
      final bitcoin = decoded['bitcoin'];
      final ethereum = decoded['ethereum'];
      if (bitcoin is Map && bitcoin['usd'] is num) {
        final usd = (bitcoin['usd'] as num).toDouble();
        if (usd > 0) out['BTC'] = 1 / usd;
      }
      if (ethereum is Map && ethereum['usd'] is num) {
        final usd = (ethereum['usd'] as num).toDouble();
        if (usd > 0) out['ETH'] = 1 / usd;
      }
    } catch (_) {
      // Non-fatal.
    }
  }

  Future<void> _fetchMetals(Map<String, double> out) async {
    for (final code in const ['XAU', 'XAG']) {
      try {
        final response = await _client
            .get(Uri.parse('$metalHost$code'))
            .timeout(timeout);
        if (response.statusCode < 200 || response.statusCode >= 300) continue;
        final decoded = jsonDecode(response.body);
        if (decoded is! Map || decoded['price'] is! num) continue;
        final usd = (decoded['price'] as num).toDouble();
        if (usd > 0) out[code] = 1 / usd;
      } catch (_) {
        // Non-fatal.
      }
    }
  }
}
