/// Cross-screen selection: a ledger entry chosen for restore/receipt.
library;

import 'package:flutter_riverpod/legacy.dart';

import '../core/ledger.dart';

final selectedEntryProvider = StateProvider<ConversionEntry?>((ref) => null);

/// Index of the visible drawer destination.
final selectedTabProvider = StateProvider<int>((ref) => 0);
