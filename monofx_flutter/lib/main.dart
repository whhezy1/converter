import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'state/preferences.dart';
import 'theme/mono_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Own the container so persisted theme is applied before the first frame.
  final container = ProviderContainer();
  await container.read(themeModeProvider.notifier).initialize();
  await container.read(displayPrefsProvider.notifier).initialize();
  applySystemUi(container.read(themeModeProvider));

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MonoFxApp(),
    ),
  );
}
