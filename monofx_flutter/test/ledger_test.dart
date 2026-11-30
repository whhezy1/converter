import 'package:flutter_test/flutter_test.dart';
import 'package:monofx_flutter/core/fees.dart';
import 'package:monofx_flutter/core/ledger.dart';

ConversionEntry sample({double feePct = 0}) => ConversionEntry(
      id: 'mnxyz123',
      ts: 1764480000000,
      raw: '100+2×3',
      from: 'USD',
      to: 'EUR',
      rate: 0.92,
      result: 93.96,
      feePct: feePct,
    );

void main() {
  test('entry amount evaluates the frozen expression', () {
    expect(entryAmount(sample()), 106);
  });

  test('receipt reference is short and deterministic', () {
    final ref = entryRef(sample());
    expect(ref, matches(RegExp(r'^MF-[0-9A-Z]{6}$')));
    expect(ref, entryRef(sample()));
  });

  test('receipt text carries rate, result and fee lines', () {
    final text = receiptText(sample(), account: 'DEMO <demo@monofx.app>');
    expect(text, contains('◐ MONO FX — CONVERSION RECEIPT'));
    expect(text, contains('ACCOUNT   DEMO <demo@monofx.app>'));
    expect(text, contains('RATE      1 USD = 0.9200 EUR'));
    expect(text, contains('106.00 USD'));
    expect(text, contains('93.96 EUR'));
    expect(text, isNot(contains('FEE')));

    final withFee = receiptText(sample(feePct: 3));
    expect(withFee, contains('FEE       3% SIMULATED MARKUP'));
    expect(withFee, contains('NET GET'));
  });

  test('CSV export has a stable header and one row per entry', () {
    final csv = buildCsv([sample()]);
    final lines = csv.split('\n');
    expect(lines.first, 'timestamp_iso,ref,from,to,amount,rate,result,fee_pct');
    expect(lines.length, 2);
    expect(lines.last, contains(',USD,EUR,106.00000000,0.9200000000,93.96000000,0.0'));
  });

  test('parseEntries drops malformed persisted rows', () {
    final parsed = parseEntries([
      sample().toJson(),
      {'id': 'bad', 'raw': '???'},
      'not a map',
    ]);
    expect(parsed.length, 1);
    expect(parsed.first.from, 'USD');
  });

  test('fee presets compute exact deltas and net amount', () {
    expect(feePresets, [0, 1.5, 3, 5]);
    expect(feeAmount(100, 3), closeTo(3, 1e-12));
    expect(netAmount(100, 3), closeTo(97, 1e-12));
    expect(feeLabel(1.5), '1.5%');
    expect(feeLabel(3), '3%');
  });
}
