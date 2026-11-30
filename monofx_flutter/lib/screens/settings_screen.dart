/// Settings: theme, precision and regional number formatting.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/money.dart';
import '../state/preferences.dart';
import '../theme/mono_colors.dart';
import '../theme/mono_theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.mono;
    final mode = ref.watch(themeModeProvider);
    final prefs = ref.watch(displayPrefsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _SectionLabel(label: 'APPEARANCE', colors: c),
        _Row(
          colors: c,
          title: 'PAPER THEME',
          subtitle: mode == ThemeMode.light ? 'ON' : 'OFF',
          trailing: Switch(
            value: mode == ThemeMode.light,
            onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
            activeThumbColor: c.invert,
            activeTrackColor: c.muted,
            inactiveThumbColor: c.faint,
            inactiveTrackColor: c.line,
          ),
        ),
        const SizedBox(height: 18),
        _SectionLabel(label: 'PRECISION', colors: c),
        _ChoiceRow<PrecisionPref>(
          colors: c,
          values: const [
            PrecisionPref.auto,
            PrecisionPref.p2,
            PrecisionPref.p4,
            PrecisionPref.p6,
          ],
          labels: const ['AUTO', '2 DP', '4 DP', '6 DP'],
          selected: prefs.precision,
          onSelect: (value) => ref
              .read(displayPrefsProvider.notifier)
              .update(prefs.copyWith(precision: value)),
        ),
        const SizedBox(height: 18),
        _SectionLabel(label: 'NUMBER FORMAT', colors: c),
        _ChoiceRow<String>(
          colors: c,
          values: const ['en_US', 'de_DE'],
          labels: const ['1,250.50', '1.250,50'],
          selected: prefs.locale,
          onSelect: (value) => ref
              .read(displayPrefsProvider.notifier)
              .update(prefs.copyWith(locale: value)),
        ),
        const SizedBox(height: 26),
        Text(
          'MONO FX · FLUTTER EDITION\n'
          'ALL DATA STAYS ON THIS DEVICE.\n'
          'RATES ARE INDICATIVE ONLY.',
          style: TextStyle(
            color: c.faint,
            fontSize: 9,
            letterSpacing: 1.6,
            height: 1.7,
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.colors});

  final String label;
  final MonoColors colors;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          label,
          style: TextStyle(
            color: colors.faint,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.colors,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final MonoColors colors;
  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: colors.faint,
                      fontSize: 9,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            trailing,
          ],
        ),
      );
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.colors,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final MonoColors colors;
  final List<T> values;
  final List<String> labels;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => onSelect(values[i]),
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == values[i] ? colors.invert : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      color: selected == values[i] ? colors.invertText : colors.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
