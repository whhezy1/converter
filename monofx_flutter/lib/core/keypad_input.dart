/// Pure keypad-entry state machine.
///
/// Ported from `handlePress` in `src/App.tsx` so it can be unit-tested without
/// any Flutter widgets.
library;

import 'money.dart';

String _compact(double v) {
  if (!v.isFinite) return '0';
  var s = v.toStringAsFixed(8);
  s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  if (s.isEmpty || s == '-0' || s == '+0') return '0';
  return s;
}

String _lastSegment(String raw) => raw.split(RegExp(r'[+−×÷]')).last;

/// Apply one keypad key to the current raw expression string.
String applyKeypadKey(String raw, String key) {
  if (key == 'AC') return '0';

  if (key == 'del') {
    final next = raw.length <= 1 ? '0' : raw.substring(0, raw.length - 1);
    return next.isEmpty ? '0' : next;
  }

  if (key == '%') {
    final match = RegExp(r'(\d*\.?\d+)$').firstMatch(raw);
    if (match == null) return raw;
    final token = match.group(1)!;
    final value = (double.tryParse(token) ?? 0) / 100;
    return '${raw.substring(0, match.start)}${_compact(value)}';
  }

  if (exprOps.contains(key)) {
    if (raw == '0') return '0$key';
    if (exprOps.contains(raw.substring(raw.length - 1))) {
      return '${raw.substring(0, raw.length - 1)}$key';
    }
    return raw + key;
  }

  if (key == '=') {
    final value = evalExpression(raw);
    return value == null ? raw : _compact(value);
  }

  if (key == '.') {
    final last = _lastSegment(raw);
    return last.contains('.') ? raw : '$raw.';
  }

  // Digit: cap each expression segment at 12 digits.
  final last = _lastSegment(raw);
  if (last.replaceAll('.', '').length >= 12) return raw;
  if (raw == '0') return key;
  return raw + key;
}
