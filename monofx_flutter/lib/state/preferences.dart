/// Persisted display preferences (precision + regional number format).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/money.dart';
import '../data/storage.dart';

class DisplayPrefs {
  const DisplayPrefs({
    this.precision = PrecisionPref.auto,
    this.locale = 'en_US',
  });

  final PrecisionPref precision;
  final String locale;

  DisplayPrefs copyWith({PrecisionPref? precision, String? locale}) =>
      DisplayPrefs(precision: precision ?? this.precision, locale: locale ?? this.locale);

  Map<String, Object?> toJson() => {
        'precision': precision.name,
        'locale': locale,
      };

  static DisplayPrefs fromJson(Object? raw) {
    if (raw is! Map) return const DisplayPrefs();
    final precision = PrecisionPref.values.firstWhere(
      (p) => p.name == raw['precision'],
      orElse: () => PrecisionPref.auto,
    );
    final locale = raw['locale'] == 'de_DE' ? 'de_DE' : 'en_US';
    return DisplayPrefs(precision: precision, locale: locale);
  }
}

class DisplayPrefsController extends Notifier<DisplayPrefs> {
  static const _key = 'monofx:display';

  @override
  DisplayPrefs build() => const DisplayPrefs();

  Future<void> initialize() async {
    final raw = await ref.read(jsonStorageProvider).read(_key);
    if (raw == null) return;
    final prefs = DisplayPrefs.fromJson(raw);
    if (!ref.mounted) return;
    state = prefs;
    configureFormatting(locale: prefs.locale, precision: prefs.precision);
  }

  Future<void> update(DisplayPrefs prefs) async {
    state = prefs;
    configureFormatting(locale: prefs.locale, precision: prefs.precision);
    await ref.read(jsonStorageProvider).write(_key, prefs.toJson());
  }
}

final displayPrefsProvider =
    NotifierProvider<DisplayPrefsController, DisplayPrefs>(
  DisplayPrefsController.new,
);
