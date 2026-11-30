/// Money, formatting and expression math.
///
/// Ported from `src/lib/money.ts`. Keep behavior byte-for-byte compatible with
/// the web reference app: keypad expressions, precision rules and locale
/// formatting all live here.
library;

import 'dart:math' as math;

import 'package:intl/intl.dart';

import 'currencies.dart';

enum PrecisionPref { auto, p2, p4, p6 }

class FormatConfig {
  final String locale;
  final PrecisionPref precision;

  const FormatConfig({
    this.locale = 'en_US',
    this.precision = PrecisionPref.auto,
  });

  FormatConfig copyWith({String? locale, PrecisionPref? precision}) => FormatConfig(
        locale: locale ?? this.locale,
        precision: precision ?? this.precision,
      );
}

FormatConfig _format = const FormatConfig();

void configureFormatting({String? locale, PrecisionPref? precision}) {
  _format = _format.copyWith(locale: locale, precision: precision);
}

FormatConfig formatConfig() => _format;

/// Cross rate via the USD base. Returns null when data is missing/invalid.
double? crossRate(Map<String, num>? rates, String from, String to) {
  if (rates == null) return null;
  final f = rates[from];
  final t = rates[to];
  if (f == null || t == null || !f.isFinite || !t.isFinite) return null;
  return double.parse((t / f).toStringAsFixed(10));
}

int decimalsFor(String code, num value) {
  final high = highDecimal[code];
  if (high != null) return high;

  switch (_format.precision) {
    case PrecisionPref.p2:
      return 2;
    case PrecisionPref.p4:
      return 4;
    case PrecisionPref.p6:
      return 6;
    case PrecisionPref.auto:
      break;
  }

  if (zeroDecimal.contains(code)) return 0;
  final a = value.abs();
  if (a > 0 && a < 0.0001) return 6;
  if (a > 0 && a < 1) return 4;
  return 2;
}

String _fixed(num value, int maxDigits, [int? minDigits]) {
  if (!value.isFinite) return '—';
  final formatter = NumberFormat.decimalPattern(_format.locale);
  formatter.maximumFractionDigits = maxDigits;
  formatter.minimumFractionDigits = minDigits ?? maxDigits;
  return formatter.format(value);
}

/// Locale-grouped amount, e.g. 1250.5 → "1,250.50".
String formatValue(num value, String code) {
  if (!value.isFinite) return '—';
  return _fixed(value, decimalsFor(code, value));
}

/// Unit-rate formatting: more precision for small rates, grouped for big ones.
String formatRate(num value) {
  if (!value.isFinite) return '—';
  if (value > 0 && value < 0.0001) {
    return double.parse(value.toStringAsPrecision(3)).toString();
  }
  final d = value >= 1000 ? 2 : value >= 0.01 ? 4 : 6;
  return _fixed(value, d, math.min(d, 4));
}

/// Keypad operators in display form.
const String exprOps = '+−×÷';

const Map<String, String> _opMap = {'−': '-', '×': '*', '÷': '/'};

/// Evaluate a keypad expression with ×÷-before-+- precedence.
double? evalExpression(String raw) {
  if (raw.isEmpty) return null;
  var s = raw.split('').map((c) => _opMap[c] ?? c).join();
  if (s.startsWith('-')) s = '0$s';
  if (!RegExp(r'^[\d.+\-*/]+$').hasMatch(s)) return null;

  final nums = <double>[];
  final ops = <String>[];
  final re = RegExp(r'(\d*\.?\d+)|([+\-*/])');
  var lastEnd = 0;
  for (final m in re.allMatches(s)) {
    if (m.start != lastEnd) return null;
    lastEnd = m.end;
    final numToken = m.group(1);
    if (numToken != null) {
      nums.add(double.parse(numToken));
    } else {
      ops.add(m.group(2)!);
    }
  }
  if (lastEnd != s.length || nums.isEmpty) return null;
  if (ops.length > nums.length - 1 && ops.length != nums.length) return null;

  final values = List<double>.from(nums);
  final operators = ops.sublist(0, nums.length - 1);

  for (var i = 0; i < operators.length;) {
    final op = operators[i];
    if (op == '*' || op == '/') {
      final result = op == '*' ? values[i] * values[i + 1] : values[i] / values[i + 1];
      values[i] = result;
      values.removeAt(i + 1);
      operators.removeAt(i);
    } else {
      i++;
    }
  }

  var acc = values[0];
  for (var i = 0; i < operators.length; i++) {
    acc = operators[i] == '+' ? acc + values[i + 1] : acc - values[i + 1];
  }
  return acc.isFinite ? acc : null;
}

double amountOf(String raw) => evalExpression(raw) ?? 0;

String _groupSegment(String seg) {
  if (seg.isEmpty) return '';
  final parts = seg.split('.');
  final intPart = parts.first;
  final frac = parts.length > 1 ? parts[1] : null;
  try {
    final grouped = NumberFormat.decimalPattern(_format.locale)
        .format(int.parse(intPart.isEmpty ? '0' : intPart));
    return frac != null ? '$grouped.$frac' : grouped;
  } catch (_) {
    return seg;
  }
}

/// Display formatter: groups every numeric segment, keeps operators spaced.
String formatInput(String raw) {
  if (raw.isEmpty) return '0';

  // Dart's String.split does not keep RegExp capture groups (JS does), so
  // split manually to preserve the displayed operator tokens.
  final parts = <String>[];
  final buffer = StringBuffer();
  for (final char in raw.split('')) {
    if (exprOps.contains(char)) {
      parts.add(buffer.toString());
      parts.add(char);
      buffer.clear();
    } else {
      buffer.write(char);
    }
  }
  parts.add(buffer.toString());

  if (parts.length == 1) return _groupSegment(raw).isEmpty ? '0' : _groupSegment(raw);
  return parts
      .map((p) => p.length == 1 && exprOps.contains(p) ? ' $p ' : _groupSegment(p))
      .join();
}

/// True when a raw keypad string is a well-formed expression.
bool isValidRaw(dynamic raw) {
  if (raw is! String || raw.isEmpty || raw.length > 48) return false;
  return RegExp(
    r'^-?(\d{0,12}(\.\d{0,8})?)([+×÷−](?![+×÷−])(\d{0,12}(\.\d{0,8})?)?)*$',
  ).hasMatch(raw);
}

double parseAmount(String raw) {
  final n = double.tryParse(raw);
  return n != null && n.isFinite ? n : 0;
}

/* ------------------------------ deterministic ----------------------------- */

int _s32(int x) => (x & 0xFFFFFFFF).toSigned(32);

int _imul(int x, int y) => _s32((x & 0xFFFFFFFF) * (y & 0xFFFFFFFF));

int hashString(String s) {
  var h = 2166136261;
  for (final unit in s.codeUnits) {
    h ^= unit;
    h = _imul(h, 16777619);
  }
  return h & 0xFFFFFFFF;
}

double Function() mulberry32(int seed) {
  var a = seed;
  return () {
    a = _s32(a);
    a = _s32(a + 0x6d2b79f5);
    var t = _imul(a ^ (a >>> 15), 1 | a);
    t = _s32((t + _imul(t ^ (t >>> 7), 61 | t)) ^ t);
    return ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296;
  };
}

/* --------------------------------- dates ---------------------------------- */

String isoDay(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String fmtDayShort(String iso) {
  final d = DateTime.parse('${iso}T00:00:00');
  return '${_months[d.month - 1]} ${d.day}';
}

String fmtClock(int ts) {
  final d = DateTime.fromMillisecondsSinceEpoch(ts);
  final h = d.hour.toString().padLeft(2, '0');
  final m = d.minute.toString().padLeft(2, '0');
  final s = d.second.toString().padLeft(2, '0');
  return '$h:$m:$s';
}

class HistoryPoint {
  final String date;
  final double value;

  const HistoryPoint({required this.date, required this.value});
}

/// Deterministic random walk ending exactly at the live cross rate.
List<HistoryPoint> syntheticHistory(
  String from,
  String to,
  double endRate, {
  int days = 7,
}) {
  final rand = mulberry32(hashString('$from/$to/${isoDay(DateTime.now())}'));
  final values = <double>[endRate];
  for (var i = 1; i < days; i++) {
    final delta = (rand() - 0.5) * 0.012;
    values.insert(0, double.parse((values[0] / (1 + delta)).toStringAsFixed(10)));
  }
  final today = DateTime.now();
  return values.asMap().entries.map((entry) {
    final i = entry.key;
    final d = DateTime.fromMillisecondsSinceEpoch(
      today.millisecondsSinceEpoch - (days - 1 - i) * 86400000,
    );
    return HistoryPoint(date: isoDay(d), value: entry.value);
  }).toList();
}
