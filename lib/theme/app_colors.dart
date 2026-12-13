import 'package:flutter/material.dart';

/// Kinds of keypad keys, each with its own surface colour.
enum KeyKind { number, function, operator, equals }

/// Colours for one key: face, glyph and the 1px bevel lines.
@immutable
class KeyPalette {
  const KeyPalette({
    required this.face,
    required this.glyph,
    required this.bevelTop,
    required this.bevelBottom,
  });

  final Color face;
  final Color glyph;
  final Color bevelTop;
  final Color bevelBottom;

  static KeyPalette lerp(KeyPalette a, KeyPalette b, double t) => KeyPalette(
        face: Color.lerp(a.face, b.face, t)!,
        glyph: Color.lerp(a.glyph, b.glyph, t)!,
        bevelTop: Color.lerp(a.bevelTop, b.bevelTop, t)!,
        bevelBottom: Color.lerp(a.bevelBottom, b.bevelBottom, t)!,
      );
}

/// Design tokens for both themes, exposed as a [ThemeExtension] so that
/// theme switches animate smoothly through [AnimatedTheme].
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.number,
    required this.function,
    required this.operator,
    required this.equals,
    required this.expressionText,
    required this.resultText,
    required this.muted,
    required this.error,
    required this.divider,
    required this.sheet,
  });

  final Color background;
  final KeyPalette number;
  final KeyPalette function;
  final KeyPalette operator;
  final KeyPalette equals;
  final Color expressionText;
  final Color resultText;
  final Color muted;
  final Color error;
  final Color divider;
  final Color sheet;

  KeyPalette key(KeyKind kind) => switch (kind) {
        KeyKind.number => number,
        KeyKind.function => function,
        KeyKind.operator => operator,
        KeyKind.equals => equals,
      };

  /// "Matte Obsidian".
  static const AppColors dark = AppColors(
    background: Color(0xFF121316),
    number: KeyPalette(
      face: Color(0xFF1C1E22),
      glyph: Color(0xFFF8F9FA),
      bevelTop: Color(0xFF2A2D34),
      bevelBottom: Color(0xFF0C0D0F),
    ),
    function: KeyPalette(
      face: Color(0xFF282B30),
      glyph: Color(0xFFF8F9FA),
      bevelTop: Color(0xFF363940),
      bevelBottom: Color(0xFF0C0D0F),
    ),
    operator: KeyPalette(
      face: Color(0xFF32363E),
      glyph: Color(0xFFF4F4F6),
      bevelTop: Color(0xFF41464F),
      bevelBottom: Color(0xFF0C0D0F),
    ),
    equals: KeyPalette(
      face: Color(0xFFD96B43),
      glyph: Color(0xFFFFFFFF),
      bevelTop: Color(0xFFE6876A),
      bevelBottom: Color(0xFF8F4127),
    ),
    expressionText: Color(0xFF8E939E),
    resultText: Color(0xFFF8F9FA),
    // #6E737D nudged to #7D828C to reach 4.5:1 on the background.
    muted: Color(0xFF7D828C),
    error: Color(0xFFE5847A),
    divider: Color(0xFF24262B),
    sheet: Color(0xFF17181B),
  );

  /// "Warm Paper".
  static const AppColors light = AppColors(
    background: Color(0xFFF3EFE8),
    number: KeyPalette(
      face: Color(0xFFFBF9F5),
      glyph: Color(0xFF1A1B1E),
      bevelTop: Color(0xFFFFFFFF),
      bevelBottom: Color(0xFFDDD6CB),
    ),
    function: KeyPalette(
      face: Color(0xFFE6E0D6),
      glyph: Color(0xFF1A1B1E),
      bevelTop: Color(0xFFF3EEE6),
      bevelBottom: Color(0xFFCFC7BA),
    ),
    operator: KeyPalette(
      face: Color(0xFFD9D2C6),
      glyph: Color(0xFF1E1F22),
      bevelTop: Color(0xFFE8E2D8),
      bevelBottom: Color(0xFFC2BAAC),
    ),
    equals: KeyPalette(
      face: Color(0xFFD96B43),
      glyph: Color(0xFFFFFFFF),
      bevelTop: Color(0xFFE5845F),
      bevelBottom: Color(0xFFB4532F),
    ),
    // #7A7368 / #9A9286 nudged to #716A5F to reach 4.5:1 on paper.
    expressionText: Color(0xFF716A5F),
    resultText: Color(0xFF1A1B1E),
    muted: Color(0xFF716A5F),
    error: Color(0xFFB9473A),
    divider: Color(0xFFE2DBD0),
    sheet: Color(0xFFF8F5EF),
  );

  @override
  AppColors copyWith({
    Color? background,
    KeyPalette? number,
    KeyPalette? function,
    KeyPalette? operator,
    KeyPalette? equals,
    Color? expressionText,
    Color? resultText,
    Color? muted,
    Color? error,
    Color? divider,
    Color? sheet,
  }) =>
      AppColors(
        background: background ?? this.background,
        number: number ?? this.number,
        function: function ?? this.function,
        operator: operator ?? this.operator,
        equals: equals ?? this.equals,
        expressionText: expressionText ?? this.expressionText,
        resultText: resultText ?? this.resultText,
        muted: muted ?? this.muted,
        error: error ?? this.error,
        divider: divider ?? this.divider,
        sheet: sheet ?? this.sheet,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      number: KeyPalette.lerp(number, other.number, t),
      function: KeyPalette.lerp(function, other.function, t),
      operator: KeyPalette.lerp(operator, other.operator, t),
      equals: KeyPalette.lerp(equals, other.equals, t),
      expressionText: Color.lerp(expressionText, other.expressionText, t)!,
      resultText: Color.lerp(resultText, other.resultText, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      error: Color.lerp(error, other.error, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      sheet: Color.lerp(sheet, other.sheet, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.dark;
}
