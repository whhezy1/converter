/// Bottom keypad dock — ported from `src/components/Keypad.tsx`.
/// Voice input is deferred to a later milestone.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/mono_colors.dart';

class Keypad extends StatelessWidget {
  const Keypad({
    super.key,
    required this.onPress,
    required this.onClear,
    required this.collapsed,
    required this.onToggle,
  });

  final ValueChanged<String> onPress;
  final VoidCallback onClear;
  final bool collapsed;
  final VoidCallback onToggle;

  static const _rows = [
    ['AC', 'del', '%', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '−'],
    ['1', '2', '3', '+'],
    ['0', '.', '='],
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    return Container(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Handle(collapsed: collapsed, onToggle: onToggle),
            if (!collapsed) ...[
              _MetaRow(onClear: onClear),
              for (final row in _rows) _KeyRow(row: row, onPress: onPress, onClear: onClear),
              Padding(
                padding: const EdgeInsets.only(top: 9, bottom: 11),
                child: Container(
                  width: 112,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.line,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle({required this.collapsed, required this.onToggle});

  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    return InkWell(
      onTap: onToggle,
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedRotation(
              turns: collapsed ? 0.5 : 0,
              duration: const Duration(milliseconds: 260),
              child: Icon(Icons.keyboard_arrow_down, size: 14, color: c.faint),
            ),
            const SizedBox(width: 8),
            Text(
              collapsed ? 'KEYPAD · TAP TO OPEN' : 'KEYPAD · TAP TO HIDE',
              style: TextStyle(
                fontFamily: 'Courier New',
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.6,
                color: c.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
      child: Row(
        children: [
          InkWell(
            onTap: onClear,
            child: Text(
              'AC · CLEAR',
              style: TextStyle(
                fontFamily: 'Courier New',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
                color: c.muted,
              ),
            ),
          ),
          const Spacer(),
          Text(
            'VOICE · NEXT MILESTONE',
            style: TextStyle(
              fontFamily: 'Courier New',
              fontSize: 8,
              letterSpacing: 1.6,
              color: c.faint,
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow({required this.row, required this.onPress, required this.onClear});

  final List<String> row;
  final ValueChanged<String> onPress;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    return Row(
      children: [
        for (var i = 0; i < row.length; i++) ...[
          Expanded(
            flex: row[i] == '0' ? 2 : 1,
            child: _KeyButton(
              label: row[i],
              onTap: () {
                HapticFeedback.lightImpact();
                if (row[i] == 'AC') {
                  onClear();
                } else {
                  onPress(row[i]);
                }
              },
            ),
          ),
          if (i != row.length - 1) Container(width: 1, height: 52, color: c.line),
        ],
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    final isOp = '÷×−+='.contains(label);
    return Material(
      color: c.background,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Center(
            child: label == 'del'
                ? Icon(Icons.backspace_outlined, size: 22, color: c.text)
                : Text(
                    label,
                    style: TextStyle(
                      color: isOp ? c.muted : c.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
