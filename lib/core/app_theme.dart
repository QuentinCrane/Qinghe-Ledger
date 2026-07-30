import 'package:flutter/material.dart';

import 'qinghe_motion.dart';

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
  final generatedScheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: brightness,
  );
  final scheme = generatedScheme.copyWith(
    surface: dark ? const Color(0xFF121513) : const Color(0xFFF6F7F5),
    surfaceContainerLowest:
        dark ? const Color(0xFF0E100F) : const Color(0xFFFFFFFF),
    surfaceContainerLow:
        dark ? const Color(0xFF171A18) : const Color(0xFFFBFCFA),
    surfaceContainer:
        dark ? const Color(0xFF1D211F) : const Color(0xFFF1F3F0),
    surfaceContainerHigh:
        dark ? const Color(0xFF242925) : const Color(0xFFEAEDE9),
    surfaceContainerHighest:
        dark ? const Color(0xFF2D332F) : const Color(0xFFE2E6E1),
  );

  final baseText = ThemeData(brightness: brightness).textTheme;
  final textTheme = baseText.copyWith(
    displayLarge: baseText.displayLarge?.copyWith(fontSize: 42, letterSpacing: -1.4),
    displayMedium: baseText.displayMedium?.copyWith(fontSize: 34, letterSpacing: -1.0),
    displaySmall: baseText.displaySmall?.copyWith(fontSize: 28, letterSpacing: -.7),
    headlineLarge: baseText.headlineLarge?.copyWith(fontSize: 26),
    headlineMedium: baseText.headlineMedium?.copyWith(fontSize: 23),
    headlineSmall: baseText.headlineSmall?.copyWith(fontSize: 20),
    titleLarge: baseText.titleLarge?.copyWith(fontSize: 18),
    titleMedium: baseText.titleMedium?.copyWith(fontSize: 15),
    titleSmall: baseText.titleSmall?.copyWith(fontSize: 13),
    bodyLarge: baseText.bodyLarge?.copyWith(fontSize: 15),
    bodyMedium: baseText.bodyMedium?.copyWith(fontSize: 13.5),
    bodySmall: baseText.bodySmall?.copyWith(fontSize: 12),
    labelLarge: baseText.labelLarge?.copyWith(fontSize: 13),
    labelMedium: baseText.labelMedium?.copyWith(fontSize: 11.5),
    labelSmall: baseText.labelSmall?.copyWith(fontSize: 10.5),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    canvasColor: scheme.surface,
    dialogBackgroundColor: scheme.surface,
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    textTheme: textTheme,
    fontFamilyFallback: const [
      'Noto Sans CJK SC',
      'Microsoft YaHei',
      'sans-serif',
    ],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: QinghePageTransitionsBuilder(),
        TargetPlatform.iOS: QinghePageTransitionsBuilder(),
        TargetPlatform.macOS: QinghePageTransitionsBuilder(),
        TargetPlatform.windows: QinghePageTransitionsBuilder(),
        TargetPlatform.linux: QinghePageTransitionsBuilder(),
        TargetPlatform.fuchsia: QinghePageTransitionsBuilder(),
      },
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark
          ? const Color(0xFF18231F)
          : subtle ? const Color(0xFFF8F9F7) : const Color(0xFFFFFFFF),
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
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(scheme.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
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
