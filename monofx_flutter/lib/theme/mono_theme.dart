/// Material theme built from the monochrome palette.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/storage.dart';
import 'mono_colors.dart';

/// Theme mode with localStorage-equivalent persistence via `JsonStorage`.
class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'monofx:theme';

  @override
  ThemeMode build() => ThemeMode.dark;

  Future<void> initialize() async {
    final raw = await ref.read(jsonStorageProvider).read(_key);
    if (!ref.mounted) return;
    if (raw == 'light' || raw == 'dark') {
      state = raw == 'light' ? ThemeMode.light : ThemeMode.dark;
    }
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(jsonStorageProvider).write(
          _key,
          mode == ThemeMode.light ? 'light' : 'dark',
        );
  }

  Future<void> toggle() =>
      set(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
}

final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class MonoTheme {
  const MonoTheme._();

  static ThemeData get dark => _build(Brightness.dark, MonoColors.dark);
  static ThemeData get light => _build(Brightness.light, MonoColors.light);

  static ThemeData _build(Brightness brightness, MonoColors c) {
    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
    );

    return base.copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: c.text,
        brightness: brightness,
      ).copyWith(
        primary: c.text,
        onPrimary: c.invertText,
        surface: c.panel,
        onSurface: c.text,
        outline: c.line,
      ),
      extensions: <ThemeExtension<dynamic>>[c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: c.text),
        titleTextStyle: TextStyle(
          color: c.text,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.4,
        ),
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: c.text),
      textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.panel,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.panel,
      ),
      drawerTheme: DrawerThemeData(backgroundColor: c.panel),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.text),
    );
  }
}
