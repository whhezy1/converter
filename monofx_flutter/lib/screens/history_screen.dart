/// Conversion ledger: search, restore, delete, receipts and CSV export.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../core/ledger.dart';
import '../core/money.dart';
import '../state/history_controller.dart';
import '../state/selection.dart';
import '../theme/mono_colors.dart';
import '../widgets/receipt_sheet.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    ref.read(historyControllerProvider.notifier).initialize();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    final entries = searchEntries(ref.watch(historyControllerProvider), _query.text);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            controller: _query,
            onChanged: (_) => setState(() {}),
            style: TextStyle(color: c.text, fontSize: 12, letterSpacing: 0.6),
            cursorColor: c.invert,
            decoration: InputDecoration(
              hintText: 'SEARCH PAIR · AMOUNT · REF',
              hintStyle: TextStyle(color: c.faint, fontSize: 10, letterSpacing: 1.4),
              prefixIcon: Icon(Icons.search, size: 18, color: c.muted),
              filled: true,
              fillColor: c.panel,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: c.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: c.text),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                '${entries.length} ENTRIES',
                style: _mono(c.faint, 9, 1.8),
              ),
              const Spacer(),
              InkWell(
                onTap: entries.isEmpty ? null : () => _exportCsv(entries),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: c.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.ios_share, size: 13, color: c.muted),
                      const SizedBox(width: 6),
                      Text('EXPORT CSV', style: _mono(c.muted, 9, 1.4)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: entries.isEmpty
              ? Center(
                  child: Text(
                    'NO CONVERSIONS YET\nMAKE ONE IN THE CONVERTER',
                    textAlign: TextAlign.center,
                    style: _mono(c.faint, 10, 1.6),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _EntryTile(entry: entries[i]),
                ),
        ),
      ],
    );
  }

  Future<void> _exportCsv(List<ConversionEntry> entries) async {
    final csv = buildCsv(entries);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            utf8.encode(csv),
            name: 'monofx-history.csv',
            mimeType: 'text/csv',
          ),
        ],
        subject: 'MONO FX history',
      ),
    );
  }
}

class _EntryTile extends ConsumerWidget {
  const _EntryTile({required this.entry});

  final ConversionEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.mono;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => showReceiptSheet(context, entry),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: c.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entryRef(entry)} · ${fmtClock(entry.ts)}',
                    style: _mono(c.faint, 9, 1.4),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatValue(entryAmount(entry), entry.from)} ${entry.from}'
                    '  →  ${formatValue(entry.result, entry.to)} ${entry.to}',
                    style: TextStyle(
                      color: c.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '1 ${entry.from} = ${formatRate(entry.rate)} ${entry.to}'
                    '${entry.feePct > 0 ? ' · ${entry.feePct}% FEE' : ''}',
                    style: _mono(c.muted, 9, 1),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Use again',
              icon: Icon(Icons.replay, size: 18, color: c.muted),
              onPressed: () {
                ref.read(selectedEntryProvider.notifier).state = entry;
                ref.read(selectedTabProvider.notifier).state = 0;
              },
            ),
            IconButton(
              tooltip: 'Delete',
              icon: Icon(Icons.delete_outline, size: 18, color: c.faint),
              onPressed: () => _confirmDelete(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final c = context.mono;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.panel,
        title: Text('DELETE ENTRY?', style: _mono(c.text, 12, 1.8)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('CANCEL', style: _mono(c.muted, 10, 1.4)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('DELETE', style: _mono(c.text, 10, 1.4)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(historyControllerProvider.notifier).remove(entry.id);
    }
  }
}

TextStyle _mono(Color color, double size, double spacing) => TextStyle(
      fontFamily: 'Courier New',
      color: color,
      fontSize: size,
      fontWeight: FontWeight.w600,
      letterSpacing: spacing,
    );
