import 'package:flutter/material.dart';

abstract final class QingheColors {
  static const seed = Color(0xFF2E8B70);
  static const mint = Color(0xFF78C9AA);
  static const jade = Color(0xFF1D6F5A);
  static const ink = Color(0xFF12231E);
  static const cloud = Color(0xFFF4F8F6);
  static const danger = Color(0xFFD95F59);
  static const income = Color(0xFF287CC2);
}

Color qingheSeedColor(String name) {
  return switch (name) {
    'indigo' => const Color(0xFF6366F1),
    'violet' => const Color(0xFF8B5CF6),
    'amber' => const Color(0xFFF59E0B),
    'rose' => const Color(0xFFF43F5E),
    'blue' => const Color(0xFF3B82F6),
    'cyan' => const Color(0xFF06B6D4),
    'teal' => const Color(0xFF14B8A6),
    'lime' => const Color(0xFF84CC16),
    'orange' => const Color(0xFFF97316),
    'pink' => const Color(0xFFEC4899),
    'slate' => const Color(0xFF64748B),
    _ => QingheColors.seed,
  };
}

ThemeData qingheTheme(
  Brightness brightness, {
  Color seedColor = QingheColors.seed,
  bool compact = false,
  bool subtle = false,
}) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: brightness,
    surface: dark ? const Color(0xFF101A17) : QingheColors.cloud,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamilyFallback: const [
      'Noto Sans CJK SC',
      'Microsoft YaHei',
      'sans-serif',
    ],
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontSize: 42, height: 1.08),
      displayMedium: TextStyle(fontSize: 36, height: 1.10),
      displaySmall: TextStyle(fontSize: 30, height: 1.12),
      headlineLarge: TextStyle(fontSize: 27, height: 1.16),
      headlineMedium: TextStyle(fontSize: 24, height: 1.18),
      headlineSmall: TextStyle(fontSize: 21, height: 1.20),
      titleLarge: TextStyle(fontSize: 18, height: 1.25),
      titleMedium: TextStyle(fontSize: 16, height: 1.28),
      titleSmall: TextStyle(fontSize: 14, height: 1.30),
      bodyLarge: TextStyle(fontSize: 15, height: 1.42),
      bodyMedium: TextStyle(fontSize: 14, height: 1.42),
      bodySmall: TextStyle(fontSize: 12, height: 1.38),
      labelLarge: TextStyle(fontSize: 14, height: 1.25),
      labelMedium: TextStyle(fontSize: 12, height: 1.25),
      labelSmall: TextStyle(fontSize: 11, height: 1.22),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      },
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark
          ? const Color(0xFF18231F)
          : Colors.white.withValues(alpha: subtle ? .78 : .88),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: .45),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: compact ? 64 : 72,
      backgroundColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer.withValues(alpha: .8),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: .55),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: .45),
        ),
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: compact ? 13 : 16,
        vertical: compact ? 11 : 14,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
  );
}
