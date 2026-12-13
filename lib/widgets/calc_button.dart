import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// A tactile keypad key: rounded face with a 1px top highlight and 1px bottom
/// shade, pressing to 96% scale and 6% darker.
class CalcButton extends StatefulWidget {
  const CalcButton({
    super.key,
    required this.label,
    required this.kind,
    required this.semanticLabel,
    required this.onPressed,
    this.onLongPress,
    this.icon,
    this.fontSize = 28,
    this.monospace = false,
    this.pulse = 0,
  });

  final String label;
  final KeyKind kind;
  final String semanticLabel;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;
  final IconData? icon;
  final double fontSize;
  final bool monospace;

  /// Changing this value plays a single soft pulse.
  final int pulse;

  @override
  State<CalcButton> createState() => _CalcButtonState();
}

class _CalcButtonState extends State<CalcButton> with TickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 80),
    reverseDuration: const Duration(milliseconds: 140),
  );
  late final CurvedAnimation _pressCurve = CurvedAnimation(
    parent: _press,
    curve: Curves.easeOut,
    reverseCurve: Curves.easeOutCubic,
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  static final Animatable<double> _pulseScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.06)
          .chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.06, end: 1.0)
          .chain(CurveTween(curve: Curves.easeInOutCubic)),
      weight: 55,
    ),
  ]);

  bool get _animationsOff => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(CalcButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulse != oldWidget.pulse && widget.pulse > 0 && !_animationsOff) {
      _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pressCurve.dispose();
    _press.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _down(TapDownDetails _) {
    if (_animationsOff) return;
    _press.forward();
  }

  void _up() {
    if (_animationsOff) return;
    _press.forward().whenCompleteOrCancel(() {
      if (mounted) _press.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.colors.key(widget.kind);
    final glyph = widget.icon != null
        ? Icon(widget.icon, color: palette.glyph, size: widget.fontSize * 0.9)
        : Text(
            widget.label,
            maxLines: 1,
            style: TextStyle(
              fontFamily: widget.monospace ? AppFonts.mono : AppFonts.ui,
              fontSize: widget.fontSize,
              fontWeight:
                  widget.monospace ? FontWeight.w400 : FontWeight.w500,
              color: palette.glyph,
              height: 1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          );

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      onTap: widget.onPressed,
      onLongPress: widget.onLongPress,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _down,
        onTapUp: (_) => _up(),
        onTapCancel: _up,
        onTap: widget.onPressed,
        onLongPress: widget.onLongPress,
        child: AnimatedBuilder(
          animation: Listenable.merge([_pressCurve, _pulse]),
          builder: (context, child) {
            final p = _pressCurve.value;
            final scale = (1 - 0.04 * p) * _pulseScale.evaluate(_pulse);
            return Transform.scale(
              scale: scale,
              child: CustomPaint(
                painter: _KeyPainter(
                  face: Color.lerp(palette.face, Colors.black, 0.06 * p)!,
                  top: palette.bevelTop,
                  bottom: palette.bevelBottom,
                ),
                child: child,
              ),
            );
          },
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: glyph)),
        ),
      ),
    );
  }
}

class _KeyPainter extends CustomPainter {
  _KeyPainter({required this.face, required this.top, required this.bottom});

  static const Radius _radius = Radius.circular(18);

  final Color face;
  final Color top;
  final Color bottom;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final w = size.width;
    final h = size.height;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), _radius),
        paint..color = bottom,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h - 1), _radius),
        paint..color = top,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, 1, w, h - 2), _radius),
        paint..color = face,
      );
  }

  @override
  bool shouldRepaint(_KeyPainter old) =>
      old.face != face || old.top != top || old.bottom != bottom;
}
