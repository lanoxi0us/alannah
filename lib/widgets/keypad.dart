import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/calculator_controller.dart';
import '../logic/settings_controller.dart';
import '../theme/app_colors.dart';
import 'calc_button.dart';

class _KeySpec {
  const _KeySpec(
    this.key,
    this.label,
    this.semantic,
    this.kind, {
    this.icon,
    this.fontSize = 28,
    this.monospace = false,
  });

  final CalcKey key;
  final String label;
  final String semantic;
  final KeyKind kind;
  final IconData? icon;
  final double fontSize;
  final bool monospace;
}

_KeySpec _digit(int n) => _KeySpec(
      CalcKey.digit(n),
      '$n',
      '$n',
      KeyKind.number,
      monospace: true,
    );

/// 4 × 5 keypad with an optional scientific strip.
class Keypad extends StatelessWidget {
  const Keypad({super.key});

  static const double _outerPadding = 16;
  static const double _gap = 11;
  static const double _toggleHeight = 48;
  static const double _scientificRatio = 0.72;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CalculatorController>();
    final settings = context.watch<SettingsController>();
    final colors = context.colors;
    final animationsOff = MediaQuery.disableAnimationsOf(context);
    final decimalLabel = c.formatter.decimalSeparator;

    final rows = <List<_KeySpec>>[
      [
        _KeySpec(
          CalcKey.clear,
          c.clearLabel,
          c.showAllClear ? 'all clear' : 'clear',
          KeyKind.function,
          fontSize: 22,
        ),
        const _KeySpec(
          CalcKey.backspace,
          '',
          'delete',
          KeyKind.function,
          icon: Icons.backspace_outlined,
        ),
        const _KeySpec(CalcKey.percent, '%', 'percent', KeyKind.function,
            fontSize: 26),
        const _KeySpec(CalcKey.divide, '\u00F7', 'divide', KeyKind.operator,
            fontSize: 30),
      ],
      [
        _digit(7),
        _digit(8),
        _digit(9),
        const _KeySpec(CalcKey.multiply, '\u00D7', 'multiply', KeyKind.operator,
            fontSize: 30),
      ],
      [
        _digit(4),
        _digit(5),
        _digit(6),
        const _KeySpec(CalcKey.subtract, '\u2212', 'minus', KeyKind.operator,
            fontSize: 30),
      ],
      [
        _digit(1),
        _digit(2),
        _digit(3),
        const _KeySpec(CalcKey.add, '+', 'plus', KeyKind.operator,
            fontSize: 30),
      ],
      [
        const _KeySpec(
            CalcKey.toggleSign, '\u00B1', 'plus minus', KeyKind.number),
        _digit(0),
        _KeySpec(CalcKey.decimal, decimalLabel, 'decimal point',
            KeyKind.number,
            monospace: true),
        const _KeySpec(CalcKey.equals, '=', 'equals', KeyKind.equals,
            fontSize: 30),
      ],
    ];

    const scientific = <_KeySpec>[
      _KeySpec(CalcKey.openParen, '(', 'open bracket', KeyKind.function,
          fontSize: 22),
      _KeySpec(CalcKey.closeParen, ')', 'close bracket', KeyKind.function,
          fontSize: 22),
      _KeySpec(CalcKey.sqrt, '\u221A', 'square root', KeyKind.function,
          fontSize: 22),
      _KeySpec(CalcKey.square, 'x\u00B2', 'squared', KeyKind.function,
          fontSize: 22),
      _KeySpec(CalcKey.pi, '\u03C0', 'pi', KeyKind.function, fontSize: 22),
    ];

    Widget button(_KeySpec spec) => CalcButton(
          label: spec.label,
          kind: spec.kind,
          semanticLabel: spec.semantic,
          icon: spec.icon,
          fontSize: spec.fontSize,
          monospace: spec.monospace,
          pulse: spec.key == CalcKey.equals ? c.easterEggPulses : 0,
          onPressed: () => c.press(spec.key),
          onLongPress: spec.key == CalcKey.backspace ? c.clearAll : null,
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          _outerPadding, 0, _outerPadding, _outerPadding),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: settings.scientificOpen ? 1 : 0),
        duration: animationsOff
            ? Duration.zero
            : const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final keyWidth = (width - _gap * 3) / 4;
            final available = constraints.maxHeight - _toggleHeight;
            final units = 5 + _scientificRatio * t;
            final gaps = 4 + t;
            final rawHeight = (available - _gap * gaps) / units;
            final keyHeight =
                rawHeight.clamp(0.0, keyWidth).toDouble();
            final sciHeight = keyHeight * _scientificRatio;
            final sciWidth = (width - _gap * 4) / 5;

            Widget row(List<_KeySpec> specs, double w, double h) => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final spec in specs)
                      SizedBox(width: w, height: h, child: button(spec)),
                  ],
                );

            return Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SizedBox(
                  height: _toggleHeight,
                  child: Semantics(
                    button: true,
                    label: settings.scientificOpen
                        ? 'Hide scientific keys'
                        : 'Show scientific keys',
                    excludeSemantics: true,
                    onTap: settings.toggleScientific,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: settings.toggleScientific,
                      child: Center(
                        child: Transform.rotate(
                          angle: 3.14159265 * t,
                          child: Icon(
                            Icons.expand_less,
                            size: 22,
                            color: colors.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: t,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: _gap),
                      child: row(scientific, sciWidth, sciHeight),
                    ),
                  ),
                ),
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const SizedBox(height: _gap),
                  row(rows[i], keyWidth, keyHeight),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
