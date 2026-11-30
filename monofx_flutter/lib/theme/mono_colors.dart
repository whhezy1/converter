/// Monochrome palette as a ThemeExtension.
///
/// Replaces the CSS-variable palette in `src/index.css`. Every widget reads
/// colors through `context.mono` so theme switching stays global.
library;

import 'package:flutter/material.dart';

@immutable
class MonoColors extends ThemeExtension<MonoColors> {
  const MonoColors({
    required this.background,
    required this.panel,
    required this.sunken,
    required this.line,
    required this.text,
    required this.muted,
    required this.faint,
    required this.invert,
    required this.invertText,
  });

  final Color background;
  final Color panel;
  final Color sunken;
  final Color line;
  final Color text;
  final Color muted;
  final Color faint;
  final Color invert;
  final Color invertText;

  static const dark = MonoColors(
    background: Color(0xFF000000),
    panel: Color(0xFF09090B),
    sunken: Color(0xFF000000),
    line: Color(0xFF27272A),
    text: Color(0xFFFFFFFF),
    muted: Color(0xFFA1A1AA),
    faint: Color(0xFF52525B),
    invert: Color(0xFFFFFFFF),
    invertText: Color(0xFF000000),
  );

  static const light = MonoColors(
    background: Color(0xFFFFFFFF),
    panel: Color(0xFFF4F4F5),
    sunken: Color(0xFFFFFFFF),
    line: Color(0xFFE4E4E7),
    text: Color(0xFF09090B),
    muted: Color(0xFF52525B),
    faint: Color(0xFFA1A1AA),
    invert: Color(0xFF09090B),
    invertText: Color(0xFFFFFFFF),
  );

  @override
  MonoColors copyWith({
    Color? background,
    Color? panel,
    Color? sunken,
    Color? line,
    Color? text,
    Color? muted,
    Color? faint,
    Color? invert,
    Color? invertText,
  }) {
    return MonoColors(
      background: background ?? this.background,
      panel: panel ?? this.panel,
      sunken: sunken ?? this.sunken,
      line: line ?? this.line,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      invert: invert ?? this.invert,
      invertText: invertText ?? this.invertText,
    );
  }

  @override
  MonoColors lerp(ThemeExtension<MonoColors>? other, double t) {
    if (other is! MonoColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return MonoColors(
      background: mix(background, other.background),
      panel: mix(panel, other.panel),
      sunken: mix(sunken, other.sunken),
      line: mix(line, other.line),
      text: mix(text, other.text),
      muted: mix(muted, other.muted),
      faint: mix(faint, other.faint),
      invert: mix(invert, other.invert),
      invertText: mix(invertText, other.invertText),
    );
  }
}

extension MonoColorsX on BuildContext {
  MonoColors get mono => Theme.of(this).extension<MonoColors>() ?? MonoColors.dark;
}
