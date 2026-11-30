/// Ledger state: newest-first, capped at 100 entries, persisted on every edit.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/ledger.dart';
import '../data/history_repository.dart';

class HistoryController extends Notifier<List<ConversionEntry>> {
  bool _initialized = false;

  @override
  List<ConversionEntry> build() => const [];

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    final loaded = await ref.read(historyRepositoryProvider).load();
    if (ref.mounted) state = loaded;
  }

  Future<void> _persist(List<ConversionEntry> next) async {
    state = next;
    await ref.read(historyRepositoryProvider).save(next);
  }

  /// Logs a finished conversion. Replaces an identical most-recent entry,
  /// matching the web app's debounce behavior.
  Future<void> record(ConversionEntry entry) async {
    final current = List<ConversionEntry>.from(state);
    final last = current.isEmpty ? null : current.first;
    if (last != null &&
        last.raw == entry.raw &&
        last.from == entry.from &&
        last.to == entry.to) {
      current[0] = entry;
    } else {
      current.insert(0, entry);
    }
    await _persist(current);
  }

  Future<void> restore(ConversionEntry entry) => record(entry);

  Future<void> remove(String id) async {
    await _persist(state.where((e) => e.id != id).toList());
  }

  Future<void> clear() => _persist(const []);
}

final historyControllerProvider =
    NotifierProvider<HistoryController, List<ConversionEntry>>(
  HistoryController.new,
);

List<ConversionEntry> searchEntries(List<ConversionEntry> entries, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return entries;
  return entries.where((e) {
    return e.from.toLowerCase().contains(q) ||
        e.to.toLowerCase().contains(q) ||
        e.raw.toLowerCase().contains(q) ||
        entryRef(e).toLowerCase().contains(q);
  }).toList();
}
