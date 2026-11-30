/// Conversion ledger — ported from `src/lib/ledger.ts`.
///
/// An entry freezes the rate and result at conversion time, so history never
/// changes when live rates move. Formatting helpers here power both the
/// history list and the shareable receipt.
library;

import 'package:intl/intl.dart';

import 'currencies.dart';
import 'fees.dart';
import 'money.dart';

class ConversionEntry {
  final String id;
  final int ts;
  final String raw;
  final String from;
  final String to;
  final double rate;
  final double result;
  final double feePct;

  const ConversionEntry({
    required this.id,
    required this.ts,
    required this.raw,
    required this.from,
    required this.to,
    required this.rate,
    required this.result,
    this.feePct = 0,
  });

  ConversionEntry copyWith({
    String? id,
    int? ts,
    String? raw,
    String? from,
    String? to,
    double? rate,
    double? result,
    double? feePct,
  }) =>
      ConversionEntry(
        id: id ?? this.id,
        ts: ts ?? this.ts,
        raw: raw ?? this.raw,
        from: from ?? this.from,
        to: to ?? this.to,
        rate: rate ?? this.rate,
        result: result ?? this.result,
        feePct: feePct ?? this.feePct,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'ts': ts,
        'raw': raw,
        'from': from,
        'to': to,
        'rate': rate,
        'result': result,
        'feePct': feePct,
      };

  static ConversionEntry? fromJson(Object? value) {
    if (value is! Map) return null;
    final id = value['id'];
    final ts = value['ts'];
    final raw = value['raw'];
    final from = value['from'];
    final to = value['to'];
    final rate = value['rate'];
    final result = value['result'];
    final fee = value['feePct'] ?? 0;
    if (id is! String ||
        ts is! num ||
        raw is! String ||
        from is! String ||
        to is! String ||
        rate is! num ||
        result is! num ||
        fee is! num) {
      return null;
    }
    if (!isValidRaw(raw) || !rate.isFinite || !result.isFinite || !fee.isFinite) {
      return null;
    }
    return ConversionEntry(
      id: id,
      ts: ts.toInt(),
      raw: raw,
      from: from,
      to: to,
      rate: rate.toDouble(),
      result: result.toDouble(),
      feePct: fee.toDouble(),
    );
  }
}

/// Typed source amount of an entry (may be a keypad expression).
double entryAmount(ConversionEntry e) => amountOf(e.raw);

/// Short deterministic receipt reference, e.g. `MF-01AB2C`.
String entryRef(ConversionEntry e) {
  final parsed = int.tryParse(e.id, radix: 36) ?? 0;
  var ref = parsed.toRadixString(36).toUpperCase().padLeft(6, 'X');
  if (ref.length > 6) ref = ref.substring(ref.length - 6);
  return 'MF-$ref';
}

String _stamp(int ts) {
  final d = DateTime.fromMillisecondsSinceEpoch(ts);
  return '${isoDay(d)} ${DateFormat('HH:mm:ss').format(d)}';
}

/// Plain-text receipt for clipboard, share sheet and .txt download.
String receiptText(ConversionEntry e, {String? account}) {
  const line = '──────────────────────────────────';
  final fm = meta(e.from);
  final tm = meta(e.to);
  return [
    '◐ MONO FX — CONVERSION RECEIPT',
    line,
    'REF       ${entryRef(e)}',
    'DATE      ${_stamp(e.ts)}',
    'ACCOUNT   ${account ?? 'GUEST'}',
    line,
    'SEND      ${e.from} · ${fm.country}',
    '          ${formatValue(entryAmount(e), e.from)} ${e.from}',
    'RATE      1 ${e.from} = ${formatRate(e.rate)} ${e.to}',
    if (e.feePct > 0) ...[
      'FEE       ${feeLabel(e.feePct)} SIMULATED MARKUP',
      '          −${formatValue(e.result * (e.feePct / 100), e.to)} ${e.to}',
      'NET GET   ${formatValue(e.result * (1 - e.feePct / 100), e.to)} ${e.to}',
    ],
    'RECEIVE   ${e.to} · ${tm.country}',
    '          ${formatValue(e.result, e.to)} ${e.to}',
    line,
    'RATES BY OPEN-ER-API · INDICATIVE ONLY',
    'MONOFX — STRICTLY BLACK & WHITE',
  ].join('\n');
}

String buildCsv(List<ConversionEntry> entries) {
  const head = 'timestamp_iso,ref,from,to,amount,rate,result,fee_pct';
  final rows = entries.map((e) {
    final iso = DateTime.fromMillisecondsSinceEpoch(e.ts, isUtc: true)
        .toIso8601String()
        .replaceFirst(RegExp(r'\.\d+Z$'), 'Z');
    return [
      iso,
      entryRef(e),
      e.from,
      e.to,
      entryAmount(e).toStringAsFixed(8),
      e.rate.toStringAsFixed(10),
      e.result.toStringAsFixed(8),
      e.feePct.toString(),
    ].join(',');
  });
  return [head, ...rows].join('\n');
}

/// Parses a persisted JSON list, discarding anything malformed.
List<ConversionEntry> parseEntries(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .map(ConversionEntry.fromJson)
      .whereType<ConversionEntry>()
      .toList(growable: false);
}
