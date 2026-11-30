/// Bank/card fee simulator. Ported from the fee markup pills in the web app.
library;

const List<double> feePresets = [0, 1.5, 3, 5];

double feeAmount(double result, double pct) => result * (pct / 100);

double netAmount(double result, double pct) => result * (1 - pct / 100);

String feeLabel(double pct) =>
    pct == pct.roundToDouble() ? '${pct.round()}%' : '$pct%';
