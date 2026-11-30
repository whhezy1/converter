/// Basket multi-convert: one amount across up to ten targets.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../core/currencies.dart';
import '../core/money.dart';
import '../state/rates_controller.dart';
import '../theme/mono_colors.dart';
import '../widgets/currency_sheet.dart';

class BasketScreen extends ConsumerStatefulWidget {
  const BasketScreen({super.key});

  @override
  ConsumerState<BasketScreen> createState() => _BasketScreenState();
}

class _BasketScreenState extends ConsumerState<BasketScreen> {
  final _amount = TextEditingController(text: '100');
  final _favorites = <String>{'EUR', 'GBP', 'BTC'};
  String _from = 'USD';
  final List<String> _targets = [
    'EUR',
    'GBP',
    'JPY',
    'NGN',
    'INR',
    'BTC',
    'ETH',
    'XAU',
    'XAG',
  ];

  @override
  void initState() {
    super.initState();
    ref.read(ratesControllerProvider.notifier).initialize();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    final rates = ref.watch(ratesControllerProvider).rates;
    final amount = amountOf(_amount.text);
    final rows = _targets.map((code) {
      final rate = crossRate(rates, _from, code);
      return MapEntry(code, rate == null ? null : amount * rate);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Row(
            children: [
              InkWell(
                onTap: () => _pickFrom(rates),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: c.panel,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: c.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_from, style: _mono(c.text, 12, 1.2)),
                      const SizedBox(width: 6),
                      Icon(Icons.keyboard_arrow_down, size: 14, color: c.muted),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _amount,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(color: c.text, fontSize: 16, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    hintText: 'AMOUNT',
                    hintStyle: _mono(c.faint, 10, 1.4),
                    filled: true,
                    fillColor: c.panel,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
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
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                '${_targets.length}/10 TARGETS',
                style: _mono(c.faint, 9, 1.6),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _targets.length >= 10 ? null : () => _addTarget(rates),
                icon: Icon(Icons.add, size: 15, color: c.text),
                label: Text('ADD', style: _mono(c.text, 9, 1.4)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
              final entry = rows[i];
              return InkWell(
                onTap: () => setState(() => _targets.removeAt(i)),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: c.panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.line),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_box_outlined, size: 16, color: c.invert),
                      const SizedBox(width: 12),
                      Text(meta(entry.key).name.toUpperCase(),
                          style: _mono(c.muted, 10, 1.2)),
                      const Spacer(),
                      Text(
                        entry.value == null
                            ? '—'
                            : formatValue(entry.value!, entry.key),
                        style: TextStyle(
                          color: c.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(entry.key, style: _mono(c.muted, 9, 1)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Row(
            children: [
              Expanded(
                child: _ActionButton(
                  label: 'COPY',
                  filled: false,
                  colors: c,
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: _summary(rows)));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('BASKET COPIED')),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionButton(
                  label: 'SHARE',
                  filled: true,
                  colors: c,
                  onTap: () => SharePlus.instance.share(
                        ShareParams(
                          text: _summary(rows),
                          subject: 'MONO FX basket',
                        ),
                      ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _summary(List<MapEntry<String, double?>> rows) {
    final lines = rows
        .where((r) => r.value != null)
        .map((r) => '${r.key}  ${formatValue(r.value!, r.key)}');
    return [
      '◐ MONO FX — BASKET',
      '${_amount.text} $_from',
      ...lines,
      'RATES INDICATIVE · ${meta(_from).name.toUpperCase()} BASE',
    ].join('\n');
  }

  Future<void> _pickFrom(Map<String, double> rates) async {
    await showCurrencySheet(
      context: context,
      side: SheetSide.from,
      from: _from,
      to: _targets.first,
      rates: rates,
      favorites: _favorites,
      onSelect: (code) => setState(() => _from = code),
      onToggleFavorite: (code) => setState(() {
        if (_favorites.contains(code)) {
          _favorites.remove(code);
        } else {
          _favorites.add(code);
        }
      }),
    );
  }

  Future<void> _addTarget(Map<String, double> rates) async {
    await showCurrencySheet(
      context: context,
      side: SheetSide.to,
      from: _from,
      to: _targets.first,
      rates: rates,
      favorites: _favorites,
      onSelect: (code) => setState(() {
        if (!_targets.contains(code) && _targets.length < 10) {
          _targets.add(code);
        }
      }),
      onToggleFavorite: (code) => setState(() {
        if (_favorites.contains(code)) {
          _favorites.remove(code);
        } else {
          _favorites.add(code);
        }
      }),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.filled,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final MonoColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? c.invert : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: filled ? c.invert : c.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: filled ? c.invertText : c.text,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
          ),
        ),
      ),
    );
  }
}

TextStyle _mono(Color color, double size, double spacing) => TextStyle(
      fontFamily: 'Courier New',
      color: color,
      fontSize: size,
      fontWeight: FontWeight.w600,
      letterSpacing: spacing,
    );
