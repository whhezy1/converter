import 'package:flutter_test/flutter_test.dart';
import 'package:monofx_flutter/core/currencies.dart';
import 'package:monofx_flutter/core/money.dart';

void main() {
  setUp(() => configureFormatting(locale: 'en_US', precision: PrecisionPref.auto));

  test('currency universe is complete', () {
    // The source list has 153 entries (the README says 149).
    expect(currencies.length, 153);
    expect(meta('USD').symbol, r'$');
    expect(meta('XXX').symbol, '¤');
  });

  test('crossRate converts via USD base', () {
    expect(
      crossRate({'USD': 1, 'EUR': 0.92}, 'USD', 'EUR'),
      closeTo(0.92, 1e-10),
    );
    expect(
      crossRate({'USD': 1, 'EUR': 0.92}, 'EUR', 'USD'),
      closeTo(1 / 0.92, 1e-9),
    );
    expect(crossRate(null, 'USD', 'EUR'), isNull);
    expect(crossRate({'USD': 1}, 'USD', 'EUR'), isNull);
  });

  test('expression evaluator respects precedence', () {
    expect(evalExpression('100+2×3'), 106);
    expect(evalExpression('100+2×3='), isNull);
    expect(evalExpression('8÷2−1'), 3);
    expect(evalExpression('100+'), 100);
    expect(evalExpression('abc'), isNull);
  });

  test('formatValue honors locale, precision and zero-decimal currencies', () {
    expect(formatValue(1250.5, 'USD'), '1,250.50');
    expect(formatValue(1250.5, 'JPY'), '1,251');
    configureFormatting(locale: 'de_DE');
    expect(formatValue(1250.5, 'USD'), '1.250,50');
    configureFormatting(locale: 'en_US', precision: PrecisionPref.p4);
    expect(formatValue(1.234567, 'USD'), '1.2346');
  });

  test('formatInput groups expression segments', () {
    expect(formatInput('1234.5'), '1,234.5');
    expect(formatInput('100+250×2'), '100 + 250 × 2');
    expect(formatInput(''), '0');
  });

  test('isValidRaw guards keypad strings', () {
    expect(isValidRaw('100+2×3'), isTrue);
    expect(isValidRaw('100++2'), isFalse);
    expect(isValidRaw('1234567890123'), isFalse);
  });

  test('syntheticHistory is deterministic and ends at the live rate', () {
    const from = 'USD';
    const to = 'EUR';
    const end = 0.921;
    final a = syntheticHistory(from, to, end);
    final b = syntheticHistory(from, to, end);
    expect(a.length, 7);
    expect(a.last.value, end);
    expect(a.map((p) => p.value).toList(), b.map((p) => p.value).toList());
  });
}
