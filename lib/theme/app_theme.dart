import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Font family names declared in pubspec.yaml.
abstract final class AppFonts {
  static const String ui = 'Inter';
  static const String mono = 'JetBrainsMono';
}

abstract final class AppTheme {
  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);
  static ThemeData light() => _build(Brightness.light, AppColors.light);

  static ThemeData _build(Brightness brightness, AppColors c) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.equals.face,
      onPrimary: c.equals.glyph,
      secondary: c.operator.face,
      onSecondary: c.operator.glyph,
      secondaryContainer: c.function.face,
      onSecondaryContainer: c.resultText,
      error: c.error,
      onError: c.background,
      surface: c.sheet,
      onSurface: c.resultText,
      onSurfaceVariant: c.expressionText,
      outline: c.divider,
      outlineVariant: c.divider,
      surfaceTint: Colors.transparent,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppFonts.ui,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: <ThemeExtension<dynamic>>[c],
    );
    return base.copyWith(
      iconTheme: IconThemeData(color: c.expressionText, size: 22),
      dividerColor: c.divider,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.sheet,
        modalBackgroundColor: c.sheet,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: c.muted,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.function.face,
        contentTextStyle: TextStyle(
          fontFamily: AppFonts.ui,
          color: c.resultText,
          fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.equals.face),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.function.face,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: TextStyle(color: c.resultText, fontSize: 12),
      ),
    );
  }
}
