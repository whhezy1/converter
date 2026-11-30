/// App shell: monochrome theme, navigation drawer and view stack.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/basket_screen.dart';
import 'screens/converter_screen.dart';
import 'screens/history_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'state/selection.dart';
import 'theme/mono_colors.dart';
import 'theme/mono_theme.dart';

/// Keeps the native status/navigation bars in sync with the mono theme.
void applySystemUi(ThemeMode mode) {
  final dark = mode != ThemeMode.light;
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: dark ? const Color(0xFF000000) : Colors.white,
    systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
  ));
}

class MonoFxApp extends ConsumerWidget {
  const MonoFxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    ref.listen(themeModeProvider, (_, next) => applySystemUi(next));
    return MaterialApp(
      title: 'MONO FX',
      debugShowCheckedModeBanner: false,
      theme: MonoTheme.light,
      darkTheme: MonoTheme.dark,
      themeMode: mode,
      home: const AppShell(),
    );
  }
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  static const _labels = [
    'CONVERTER',
    'BASKET · MULTI',
    'HISTORY',
    'PROFILE',
    'SETTINGS',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.mono;
    final mode = ref.watch(themeModeProvider);
    final index = ref.watch(selectedTabProvider);

    return Scaffold(
      backgroundColor: c.background,
      drawer: MonoDrawer(
        selected: index,
        labels: _labels,
        onSelect: (i) {
          ref.read(selectedTabProvider.notifier).state = i;
          Navigator.of(context).pop();
        },
      ),
      appBar: AppBar(
        leading: Builder(
          builder: (drawerContext) => IconButton(
            tooltip: 'Open menu',
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(drawerContext).openDrawer(),
          ),
        ),
        title: const Text('◐ MONO FX'),
        actions: [
          IconButton(
            tooltip: mode == ThemeMode.dark
                ? 'Switch to paper theme'
                : 'Switch to black theme',
            icon: Icon(
              mode == ThemeMode.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: index,
          children: const [
            ConverterScreen(),
            BasketScreen(),
            HistoryScreen(),
            ProfileScreen(),
            SettingsScreen(),
          ],
        ),
      ),
    );
  }
}

class MonoDrawer extends StatelessWidget {
  const MonoDrawer({
    super.key,
    required this.selected,
    required this.labels,
    required this.onSelect,
  });

  final int selected;
  final List<String> labels;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    final icons = [
      Icons.swap_vert,
      Icons.grid_view_outlined,
      Icons.history,
      Icons.person_outline,
      Icons.settings_outlined,
    ];

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
              child: Text(
                '◐ MONO FX',
                style: TextStyle(
                  color: c.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.6,
                ),
              ),
            ),
            for (var i = 0; i < labels.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: _DrawerItem(
                  icon: icons[i],
                  label: labels[i],
                  selected: i == selected,
                  onTap: () => onSelect(i),
                ),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Text(
                'STRICTLY BLACK & WHITE\nLIVE · CACHED · OFFLINE',
                style: TextStyle(
                  color: c.faint,
                  fontSize: 10,
                  letterSpacing: 1.8,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    final bg = selected ? c.invert : Colors.transparent;
    final fg = selected ? c.invertText : c.muted;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 14),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
