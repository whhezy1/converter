/// Shareable monochrome conversion receipt with a deterministic barcode.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../core/ledger.dart';
import '../core/money.dart';
import '../theme/mono_colors.dart';

void showReceiptSheet(BuildContext context, ConversionEntry entry) {
  final c = context.mono;
  final text = receiptText(entry);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.panel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: c.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '◐ CONVERSION RECEIPT',
              style: TextStyle(
                color: c.text,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              entryRef(entry),
              style: TextStyle(color: c.faint, fontSize: 10, letterSpacing: 1.8),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: c.line),
              ),
              child: SelectableText(
                text,
                style: TextStyle(
                  color: c.text,
                  fontFamily: 'Courier New',
                  fontSize: 10.5,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 68,
              child: CustomPaint(
                painter: MonoBarcode(seed: entryRef(entry), colors: c),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ReceiptButton(
                    label: 'COPY',
                    colors: c,
                    filled: false,
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: text));
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(content: Text('RECEIPT COPIED')),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ReceiptButton(
                    label: 'SHARE',
                    colors: c,
                    filled: true,
                    onTap: () {
                      SharePlus.instance.share(
                        ShareParams(
                          text: text,
                          subject: 'MONO FX Receipt ${entryRef(entry)}',
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReceiptButton extends StatelessWidget {
  const _ReceiptButton({
    required this.label,
    required this.colors,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final MonoColors colors;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? c.invert : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: filled ? c.invert : c.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: filled ? c.invertText : c.text,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
          ),
        ),
      ),
    );
  }
}

class MonoBarcode extends CustomPainter {
  const MonoBarcode({required this.seed, required this.colors});

  final String seed;
  final MonoColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = colors.text;
    const bars = 72;
    final barWidth = size.width / bars;
    for (var i = 0; i < bars; i++) {
      final v = hashString('$seed:$i');
      final width = (1 + (v % 4)) * barWidth * 0.55;
      if (v.isEven) {
        canvas.drawRect(
          Rect.fromLTWH(i * barWidth, 0, width, size.height - 8),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(MonoBarcode oldDelegate) =>
      oldDelegate.seed != seed || oldDelegate.colors != colors;
}
