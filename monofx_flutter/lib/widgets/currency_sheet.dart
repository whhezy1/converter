/// Searchable currency picker bottom sheet.
/// Ported from `src/components/CurrencySheet.tsx` (favorites are in-memory in M1).
library;

import 'package:flutter/material.dart';

import '../core/currencies.dart';
import '../core/money.dart';
import '../theme/mono_colors.dart';

enum SheetSide { from, to }

Future<void> showCurrencySheet({
  required BuildContext context,
  required SheetSide side,
  required String from,
  required String to,
  required Map<String, double> rates,
  required Set<String> favorites,
  required ValueChanged<String> onSelect,
  required ValueChanged<String> onToggleFavorite,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    builder: (_) => CurrencySheet(
      side: side,
      from: from,
      to: to,
      rates: rates,
      favorites: favorites,
      onSelect: onSelect,
      onToggleFavorite: onToggleFavorite,
    ),
  );
}

class CurrencySheet extends StatefulWidget {
  const CurrencySheet({
    super.key,
    required this.side,
    required this.from,
    required this.to,
    required this.rates,
    required this.favorites,
    required this.onSelect,
    required this.onToggleFavorite,
  });

  final SheetSide side;
  final String from;
  final String to;
  final Map<String, double> rates;
  final Set<String> favorites;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onToggleFavorite;

  @override
  State<CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends State<CurrencySheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    final query = _controller.text.trim().toLowerCase();
    final matches = currencies.where((currency) {
      if (query.isEmpty) return true;
      return currency.code.toLowerCase().contains(query) ||
          currency.name.toLowerCase().contains(query) ||
          currency.country.toLowerCase().contains(query) ||
          currency.symbol.toLowerCase().contains(query);
    }).toList();

    final pinned = matches.where((x) => widget.favorites.contains(x.code)).toList();
    final rest = matches.where((x) => !widget.favorites.contains(x.code)).toList();
    final current = widget.side == SheetSide.from ? widget.from : widget.to;
    final other = widget.side == SheetSide.from ? widget.to : widget.from;

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.side == SheetSide.from ? 'SELECT SOURCE' : 'SELECT TARGET',
                      style: TextStyle(
                        color: c.text,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.4,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: c.muted),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: c.text, fontSize: 14),
                cursorColor: c.invert,
                decoration: InputDecoration(
                  hintText: 'SEARCH CODE · NAME · COUNTRY · SYMBOL',
                  hintStyle: TextStyle(
                    fontFamily: 'Courier New',
                    color: c.faint,
                    fontSize: 10,
                    letterSpacing: 1.2,
                  ),
                  filled: true,
                  fillColor: c.sunken,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.muted),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                children: [
                  if (pinned.isNotEmpty) _SectionLabel(label: 'PINNED', color: c.faint),
                  for (final currency in pinned)
                    _CurrencyRow(
                      currency: currency,
                      selected: currency.code == current,
                      isOther: currency.code == other,
                      otherLabel: widget.side == SheetSide.from ? 'TARGET' : 'SOURCE',
                      favorite: true,
                      rate: crossRate(widget.rates, 'USD', currency.code),
                      color: c,
                      onSelect: () {
                        widget.onSelect(currency.code);
                        Navigator.of(context).pop();
                      },
                      onToggleFavorite: () => widget.onToggleFavorite(currency.code),
                    ),
                  if (pinned.isNotEmpty && rest.isNotEmpty)
                    _SectionLabel(label: 'ALL CURRENCIES', color: c.faint),
                  for (final currency in rest)
                    _CurrencyRow(
                      currency: currency,
                      selected: currency.code == current,
                      isOther: currency.code == other,
                      otherLabel: widget.side == SheetSide.from ? 'TARGET' : 'SOURCE',
                      favorite: false,
                      rate: crossRate(widget.rates, 'USD', currency.code),
                      color: c,
                      onSelect: () {
                        widget.onSelect(currency.code);
                        Navigator.of(context).pop();
                      },
                      onToggleFavorite: () => widget.onToggleFavorite(currency.code),
                    ),
                  if (matches.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(30),
                      child: Center(
                        child: Text(
                          'NO MATCHES',
                          style: TextStyle(
                            fontFamily: 'Courier New',
                            color: c.faint,
                            fontSize: 10,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Courier New',
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.4,
        ),
      ),
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  const _CurrencyRow({
    required this.currency,
    required this.selected,
    required this.isOther,
    required this.otherLabel,
    required this.favorite,
    required this.rate,
    required this.color,
    required this.onSelect,
    required this.onToggleFavorite,
  });

  final Currency currency;
  final bool selected;
  final bool isOther;
  final String otherLabel;
  final bool favorite;
  final double? rate;
  final MonoColors color;
  final VoidCallback onSelect;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final c = color;
    final fg = selected ? c.invertText : c.text;
    final sub = selected ? c.invertText.withValues(alpha: 0.65) : c.muted;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: selected ? c.invert : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onSelect,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? c.invertText : c.sunken,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: selected ? c.invertText : c.line),
                      ),
                      child: Text(
                        currency.symbol,
                        style: TextStyle(
                          color: selected ? c.invert : c.text,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                currency.code,
                                style: TextStyle(
                                  color: fg,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                ),
                              ),
                              if (isOther) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: selected ? sub : c.line,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    otherLabel,
                                    style: TextStyle(
                                      color: sub,
                                      fontFamily: 'Courier New',
                                      fontSize: 7,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${currency.name.toUpperCase()} · ${currency.country.toUpperCase()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: sub,
                              fontFamily: 'Courier New',
                              fontSize: 8,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      rate == null ? '—' : formatRate(rate!),
                      style: TextStyle(
                        color: sub,
                        fontFamily: 'Courier New',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          InkWell(
            onTap: onToggleFavorite,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(
                favorite ? Icons.star : Icons.star_border,
                size: 16,
                color: selected ? c.invertText : c.faint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
