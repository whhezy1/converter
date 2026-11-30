/// Profile: local guest identity and ledger housekeeping.
///
/// Full account auth is planned for a later milestone; this screen already
/// exposes the per-device data boundary so the UI never implies cloud sync.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/history_controller.dart';
import '../state/selection.dart';
import '../theme/mono_colors.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.mono;
    final count = ref.watch(historyControllerProvider).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
      children: [
        Center(
          child: Container(
            width: 78,
            height: 78,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.invert,
              shape: BoxShape.circle,
            ),
            child: Text(
              '◐',
              style: TextStyle(color: c.invertText, fontSize: 36),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            'GUEST · THIS DEVICE',
            style: TextStyle(
              color: c.text,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            'NO ACCOUNT REQUIRED · NO DATA LEAVES YOUR PHONE',
            textAlign: TextAlign.center,
            style: TextStyle(color: c.faint, fontSize: 9, letterSpacing: 1.4),
          ),
        ),
        const SizedBox(height: 28),
        _Stat(colors: c, label: 'SAVED CONVERSIONS', value: '$count'),
        const SizedBox(height: 10),
        _Stat(colors: c, label: 'RATES', value: 'LIVE · CACHED · OFFLINE'),
        const SizedBox(height: 22),
        InkWell(
          onTap: count == 0 ? null : () => _confirmClear(context, ref),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.line),
            ),
            child: Text(
              'CLEAR LOCAL HISTORY',
              style: TextStyle(
                color: c.muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'ACCOUNTS, FOLDERS AND RATE ALERTS ARRIVE IN A LATER RELEASE. '
          'YOUR HISTORY AND SETTINGS ARE ALREADY PERSISTED LOCALLY.',
          style: TextStyle(color: c.faint, fontSize: 9, letterSpacing: 1.4, height: 1.7),
        ),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final c = context.mono;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.panel,
        title: Text(
          'CLEAR ALL HISTORY?',
          style: TextStyle(
            color: c.text,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('CANCEL', style: TextStyle(color: c.muted, fontSize: 10)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('CLEAR', style: TextStyle(color: c.text, fontSize: 10)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(historyControllerProvider.notifier).clear();
      ref.read(selectedEntryProvider.notifier).state = null;
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.colors, required this.label, required this.value});

  final MonoColors colors;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: colors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.line),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: colors.faint,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                color: colors.text,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      );
}
