import 'package:flutter_test/flutter_test.dart';
import 'package:monofx_flutter/core/keypad_input.dart';

void main() {
  test('clear and backspace behave like the native pad', () {
    expect(applyKeypadKey('100', 'AC'), '0');
    expect(applyKeypadKey('100', 'del'), '10');
    expect(applyKeypadKey('1', 'del'), '0');
    expect(applyKeypadKey('0', 'del'), '0');
  });

  test('operators replace a trailing operator', () {
    expect(applyKeypadKey('0', '+'), '0+');
    expect(applyKeypadKey('100+', '×'), '100×');
    expect(applyKeypadKey('100', '×'), '100×');
  });

  test('decimal point is allowed once per segment', () {
    expect(applyKeypadKey('100', '.'), '100.');
    expect(applyKeypadKey('100.', '.'), '100.');
    expect(applyKeypadKey('100+2.', '.'), '100+2.');
    expect(applyKeypadKey('100+2', '.'), '100+2.');
  });

  test('percent applies to the number being typed', () {
    expect(applyKeypadKey('50', '%'), '0.5');
    expect(applyKeypadKey('100+50', '%'), '100+0.5');
  });

  test('equals evaluates and compacts the result', () {
    expect(applyKeypadKey('100+2×3', '='), '106');
    expect(applyKeypadKey('10÷4', '='), '2.5');
    expect(applyKeypadKey('abc', '='), 'abc');
  });

  test('digits cap each segment at 12 digits', () {
    expect(applyKeypadKey('123456789012', '3'), '123456789012');
    expect(applyKeypadKey('12345678901', '2'), '123456789012');
    expect(applyKeypadKey('0', '7'), '7');
  });
}
