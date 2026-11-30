import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monofx_flutter/app.dart';
import 'package:monofx_flutter/core/currencies.dart';
import 'package:monofx_flutter/data/connectivity.dart';
import 'package:monofx_flutter/data/rates_repository.dart';

class FakeRatesRepository implements RatesRepository {
  static const rate = 0.9;

  @override
  Future<RatesSnapshot> load() async => RatesSnapshot(
        rates: {...fallbackRates, 'EUR': rate},
        status: RateStatus.cached,
        lastUpdated: 1,
      );

  @override
  Future<RatesSnapshot> refresh({required bool online}) async => RatesSnapshot(
        rates: {...fallbackRates, 'EUR': rate},
        status: RateStatus.live,
        lastUpdated: 2,
        online: online,
      );
}

class FakeConnectivity implements ConnectivityService {
  @override
  Future<bool> isOnline() async => true;

  @override
  Stream<bool> watchOnline() => const Stream<bool>.empty();
}

Widget _buildApp() {
  return ProviderScope(
    overrides: [
      ratesRepositoryProvider.overrideWithValue(FakeRatesRepository()),
      connectivityServiceProvider.overrideWithValue(FakeConnectivity()),
    ],
    child: const MonoFxApp(),
  );
}

void main() {
  testWidgets('converter renders a converted result', (WidgetTester tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('CONVERTED · RECEIVING'), findsOneWidget);
    expect(find.text('90.00'), findsOneWidget);
  });

  testWidgets('keypad updates the expression and result', (WidgetTester tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pump();

    await tester.tap(find.text('AC'));
    await tester.pump();
    expect(find.text('0'), findsWidgets);

    await tester.tap(find.text('7'));
    await tester.pump();
    // One in the amount display, one on the keypad key.
    expect(find.text('7'), findsNWidgets(2));

    await tester.tap(find.text('='));
    await tester.pump();
    expect(find.text('6.30'), findsOneWidget);
  });
}
