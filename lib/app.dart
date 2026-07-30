import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_theme.dart';
import 'features/shell.dart';
import 'state/ledger_scope.dart';
import 'state/ledger_store.dart';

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
            locale: const Locale('zh', 'CN'),
            supportedLocales: const [Locale('zh', 'CN')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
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
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  disableAnimations:
                      media.disableAnimations || store.reducedMotion,
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
