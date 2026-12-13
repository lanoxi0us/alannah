import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A single line of text that measures itself with [TextPainter] and shrinks
/// smoothly from [maxFontSize] to [minFontSize] to fit its width. Beyond the
/// minimum it scrolls horizontally, pinned to the end.
///
/// Size and colour changes animate with [AnimatedDefaultTextStyle].
class AutoSizeLine extends StatelessWidget {
  const AutoSizeLine({
    super.key,
    required this.text,
    required this.maxFontSize,
    required this.minFontSize,
    required this.color,
    this.fontFamily = AppFonts.mono,
    this.fontWeight = FontWeight.w400,
    this.duration = const Duration(milliseconds: 220),
    this.curve = Curves.easeOutCubic,
  });

  final String text;
  final double maxFontSize;
  final double minFontSize;
  final Color color;
  final String fontFamily;
  final FontWeight fontWeight;
  final Duration duration;
  final Curve curve;

  TextStyle _style(double size) => TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: fontWeight,
        color: color,
        height: 1.15,
        letterSpacing: fontFamily == AppFonts.mono ? -0.02 * size : 0,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  double _measure(String value, double size, TextDirection direction) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: _style(size)),
      textDirection: direction,
      maxLines: 1,
      textScaler: TextScaler.noScaling,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  double _fit(double maxWidth, TextDirection direction) {
    if (text.isEmpty || !maxWidth.isFinite || maxWidth <= 0) return maxFontSize;
    var size = maxFontSize;
    var width = _measure(text, size, direction);
    for (var i = 0; i < 4 && width > maxWidth && size > minFontSize; i++) {
      size = (size * maxWidth / width * 0.995).clamp(minFontSize, maxFontSize);
      width = _measure(text, size, direction);
    }
    return size;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = _fit(constraints.maxWidth, Directionality.of(context));
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          physics: const ClampingScrollPhysics(),
          child: AnimatedDefaultTextStyle(
            style: _style(size),
            duration: duration,
            curve: curve,
            child: Text(
              text,
              maxLines: 1,
              softWrap: false,
              textScaler: TextScaler.noScaling,
            ),
          ),
        );
      },
    );
  }
}
