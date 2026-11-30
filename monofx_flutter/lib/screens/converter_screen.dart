/// Converter home screen — milestone M1.
///
/// Ported from the main conversion card in `src/App.tsx`.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/currencies.dart';
import '../core/fees.dart';
import '../core/keypad_input.dart';
import '../core/ledger.dart';
import '../core/money.dart';
import '../state/history_controller.dart';
import '../state/rates_controller.dart';
import '../state/selection.dart';
import '../theme/mono_colors.dart';
import '../widgets/currency_sheet.dart';
import '../widgets/keypad.dart';
import '../widgets/rate_banner.dart';
import '../widgets/receipt_sheet.dart';

class ConverterScreen extends ConsumerStatefulWidget {
  const ConverterScreen({super.key});

  @override
  ConsumerState<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends ConsumerState<ConverterScreen> {
  String _from = 'USD';
  String _to = 'EUR';
  String _raw = '100';
  bool _collapsed = false;
  bool _inverted = false;
  bool _copied = false;
  final Set<String> _favorites = {'EUR', 'GBP', 'JPY'};
  Timer? _copyTimer;
  Timer? _logTimer;
  bool _touched = false;
  double _feePct = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ratesControllerProvider.notifier).initialize();
      ref.read(historyControllerProvider.notifier).initialize();
    });
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    _logTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    final state = ref.watch(ratesControllerProvider);
    ref.listen<ConversionEntry?>(selectedEntryProvider, (_, entry) {
      if (entry == null) return;
      setState(() {
        _from = entry.from;
        _to = entry.to;
        _raw = entry.raw;
        _feePct = entry.feePct;
      });
      ref.read(selectedEntryProvider.notifier).state = null;
    });
    final rate = crossRate(state.rates, _from, _to);
    final converted = rate == null ? null : amountOf(_raw) * rate;
    final convertedStr = converted == null ? '—' : formatValue(converted, _to);

    final fromLen = _raw.replaceAll('.', '').length;
    final amountSize = fromLen > 10 ? 26.0 : fromLen > 7 ? 36.0 : 44.0;
    final resultSize = convertedStr.length > 14 ? 24.0 : convertedStr.length > 9 ? 30.0 : 36.0;

    final displayRate = _inverted && rate != null && rate != 0 ? 1 / rate : rate;
    final rateLabel = rate == null
        ? 'RATE UNAVAILABLE ⇄'
        : _inverted
            ? '1 $_to = ${formatRate(displayRate!)} $_from ⇄'
            : '1 $_from = ${formatRate(displayRate!)} $_to ⇄';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: RateBanner(
            state: state,
            onRefresh: () => ref.read(ratesControllerProvider.notifier).refresh(),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _QuickPairs(
                  from: _from,
                  to: _to,
                  onTap: _handleChip,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                    decoration: BoxDecoration(
                      color: c.panel,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: c.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _label('AMOUNT · SENDING', c.faint),
                            CurrencyButton(
                              code: _from,
                              color: c,
                              onTap: () => _openSheet(SheetSide.from),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                formatInput(_raw),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: c.text,
                                  fontSize: amountSize,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const _Caret(),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${meta(_from).name.toUpperCase()} · ${meta(_from).country.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _monoStyle(c.faint, 8, 1.6),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(child: Divider(color: c.line, height: 1)),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: InkWell(
                                onTap: _swap,
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: c.invert,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(color: c.panel, blurRadius: 0, spreadRadius: 6),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.swap_vert,
                                    color: c.invertText,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: c.line, height: 1)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _label('CONVERTED · RECEIVING', c.faint),
                            CurrencyButton(
                              code: _to,
                              color: c,
                              onTap: () => _openSheet(SheetSide.to),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                convertedStr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: c.text,
                                  fontSize: resultSize,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.8,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _to,
                              style: _monoStyle(c.muted, 10, 1.4),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Divider(color: c.line, height: 1),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: rate == null
                                    ? null
                                    : () {
                                        HapticFeedback.lightImpact();
                                        setState(() => _inverted = !_inverted);
                                      },
                                child: Text(
                                  rateLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _monoStyle(
                                    rate == null ? c.faint : c.muted,
                                    10,
                                    1,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              onTap: converted == null ? null : _copy,
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _copied ? c.invert : Colors.transparent,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: _copied ? c.invert : c.line),
                                ),
                                child: Text(
                                  _copied ? 'COPIED ✓' : 'COPY',
                                  style: _monoStyle(
                                    _copied ? c.invertText : c.muted,
                                    9,
                                    1.6,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _label('BANK / CARD FEE SIMULATOR', c.faint),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final preset in feePresets) ...[
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  setState(() => _feePct = preset);
                                },
                                child: Container(
                                  height: 32,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: preset == _feePct ? c.invert : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: preset == _feePct ? c.invert : c.line,
                                    ),
                                  ),
                                  child: Text(
                                    feeLabel(preset),
                                    style: _monoStyle(
                                      preset == _feePct ? c.invertText : c.muted,
                                      9,
                                      1.2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                      if (_feePct > 0 && converted != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _label('YOU GET', c.muted),
                            const Spacer(),
                            Text(
                              '${formatValue(netAmount(converted, _feePct), _to)} $_to',
                              style: TextStyle(
                                color: c.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          HapticFeedback.lightImpact();
                          final entry = await _logEntry();
                          if (context.mounted && entry != null) {
                            showReceiptSheet(context, entry);
                          }
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.invert,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'SAVE & OPEN RECEIPT',
                            style: _monoStyle(c.invertText, 10, 1.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Keypad(
          collapsed: _collapsed,
          onToggle: () => setState(() => _collapsed = !_collapsed),
          onPress: (key) {
            setState(() => _raw = applyKeypadKey(_raw, key));
            _markTouched();
          },
          onClear: () {
            setState(() => _raw = applyKeypadKey(_raw, 'AC'));
            _markTouched();
          },
        ),
      ],
    );
  }

  void _swap() {
    HapticFeedback.lightImpact();
    _markTouched();
    setState(() {
      final previous = _from;
      _from = _to;
      _to = previous;
      _inverted = false;
    });
  }

  void _handleChip(String code) {
    HapticFeedback.lightImpact();
    _markTouched();
    setState(() {
      if (code == _from || code == _to) {
        final previous = _from;
        _from = _to;
        _to = previous;
        _inverted = false;
      } else {
        _to = _from;
        _from = code;
      }
    });
  }

  Future<void> _openSheet(SheetSide side) async {
    await showCurrencySheet(
      context: context,
      side: side,
      from: _from,
      to: _to,
      rates: ref.read(ratesControllerProvider).rates,
      favorites: _favorites,
      onSelect: (code) {
        _markTouched();
        setState(() {
          if (side == SheetSide.from) {
            _from = code;
            if (_from == _to) _to = side == SheetSide.from ? 'USD' : 'EUR';
          } else {
            _to = code;
            if (_to == _from) _from = 'USD';
          }
        });
      },
      onToggleFavorite: (code) {
        setState(() {
          if (_favorites.contains(code)) {
            _favorites.remove(code);
          } else {
            _favorites.add(code);
          }
        });
      },
    );
  }

  /// Debounce mirror of the web app's auto-logging after a user action.
  void _markTouched() {
    _touched = true;
    _logTimer?.cancel();
    _logTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted || !_touched) return;
      _touched = false;
      unawaited(_logEntry());
    });
  }

  Future<ConversionEntry?> _logEntry() async {
    final rate = crossRate(ref.read(ratesControllerProvider).rates, _from, _to);
    if (rate == null) return null;
    final amount = amountOf(_raw);
    if (amount <= 0) return null;
    _touched = false;
    _logTimer?.cancel();
    final now = DateTime.now().millisecondsSinceEpoch;
    final entry = ConversionEntry(
      id: now.toRadixString(36),
      ts: now,
      raw: _raw,
      from: _from,
      to: _to,
      rate: rate,
      result: amount * rate,
      feePct: _feePct,
    );
    await ref.read(historyControllerProvider.notifier).record(entry);
    return entry;
  }

  Future<void> _copy() async {
    final state = ref.read(ratesControllerProvider);
    final rate = crossRate(state.rates, _from, _to);
    if (rate == null) return;
    final converted = amountOf(_raw) * rate;
    await Clipboard.setData(ClipboardData(text: formatValue(converted, _to)));
    if (!mounted) return;
    setState(() => _copied = true);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
  }
}

TextStyle _monoStyle(Color color, double size, double spacing) => TextStyle(
      fontFamily: 'Courier New',
      color: color,
      fontSize: size,
      fontWeight: FontWeight.w600,
      letterSpacing: spacing,
    );

Widget _label(String text, Color color) => Text(text, style: _monoStyle(color, 9, 2.2));

class CurrencyButton extends StatelessWidget {
  const CurrencyButton({
    super.key,
    required this.code,
    required this.color,
    required this.onTap,
  });

  final String code;
  final MonoColors color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.invert,
                shape: BoxShape.circle,
              ),
              child: Text(
                meta(code).symbol,
                style: TextStyle(
                  color: c.invertText,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              code,
              style: TextStyle(
                color: c.text,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, size: 12, color: c.muted),
          ],
        ),
      ),
    );
  }
}

class _QuickPairs extends StatelessWidget {
  const _QuickPairs({
    required this.from,
    required this.to,
    required this.onTap,
  });

  final String from;
  final String to;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _label('QUICK PAIRS', c.faint),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: _label('■ SENDS  □ RECEIVES', c.faint),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final code in quickCodes) ...[
                  _QuickChip(
                    code: code,
                    state: code == from
                        ? 2
                        : code == to
                            ? 1
                            : 0,
                    color: c,
                    onTap: () => onTap(code),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.code,
    required this.state,
    required this.color,
    required this.onTap,
  });

  final String code;
  final int state;
  final MonoColors color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = color;
    final filled = state == 2;
    final outlined = state == 1;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: filled ? c.invert : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: filled || outlined ? c.invert : c.line,
          ),
        ),
        child: Text(
          code,
          style: _monoStyle(
            filled ? c.invertText : outlined ? c.text : c.muted,
            11,
            1.4,
          ),
        ),
      ),
    );
  }
}

class _Caret extends StatefulWidget {
  const _Caret();

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 530),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    return FadeTransition(
      opacity: _controller,
      child: Container(
        width: 3,
        height: 36,
        decoration: BoxDecoration(
          color: c.invert,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}
