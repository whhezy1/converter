/// Conversion ledger storage, mirroring the web app's per-user localStorage.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/ledger.dart';
import 'storage.dart';

abstract class HistoryRepository {
  Future<List<ConversionEntry>> load();
  Future<void> save(List<ConversionEntry> entries);
}

class PreferencesHistoryRepository implements HistoryRepository {
  PreferencesHistoryRepository(this._storage);

  static const key = 'monofx:ledger:v1';
  static const maxEntries = 100;

  final JsonStorage _storage;

  @override
  Future<List<ConversionEntry>> load() async =>
      parseEntries(await _storage.read(key));

  @override
  Future<void> save(List<ConversionEntry> entries) async {
    final trimmed = entries.take(maxEntries).toList();
    await _storage.write(key, trimmed.map((e) => e.toJson()).toList());
  }
}

final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  return PreferencesHistoryRepository(ref.read(jsonStorageProvider));
});
