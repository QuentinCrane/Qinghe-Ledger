import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'features/shell.dart';
import 'state/ledger_scope.dart';
import 'state/ledger_store.dart';
import 'widgets/qinghe_widgets.dart';

class QingheApp extends StatelessWidget {
  const QingheApp({
    super.key,
    required this.store,
  });

  final LedgerStore store;

  @override
  Widget build(BuildContext context) {
    return LedgerScope(
      store: store,
      child: AnimatedBuilder(
        animation: store,
        builder: (context, child) {
          final seed = qingheSeedColor(store.themeColor);
          final compact = store.layoutDensity == 'compact';
          final subtle = store.themeIntensity == 'subtle';
          final mode = switch (store.themeMode) {
            'dark' => ThemeMode.dark,
            'system' => ThemeMode.system,
            'time' => store.darkMode ? ThemeMode.dark : ThemeMode.light,
            _ => ThemeMode.light,
          };
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: '青荷记账',
            theme: qingheTheme(
              Brightness.light,
              seedColor: seed,
              compact: compact,
              subtle: subtle,
            ),
            darkTheme: qingheTheme(
              Brightness.dark,
              seedColor: seed,
              compact: compact,
              subtle: subtle,
            ),
            themeMode: mode,
            builder: (context, child) => AmbientBackground(
              child: child ?? const SizedBox.shrink(),
            ),
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
