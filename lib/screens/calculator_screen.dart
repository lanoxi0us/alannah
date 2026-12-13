import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../logic/calculator_controller.dart';
import '../logic/settings_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/display_panel.dart';
import '../widgets/history_sheet.dart';
import '../widgets/keypad.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/top_bar.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late final CalculatorController _calc;
  late final SettingsController _settings;

  @override
  void initState() {
    super.initState();
    _calc = context.read<CalculatorController>();
    _settings = context.read<SettingsController>();
    _calc.onHaptic = _haptic;
  }

  @override
  void dispose() {
    _calc.onHaptic = null;
    super.dispose();
  }

  void _haptic(CalcHaptic h) {
    if (!_settings.haptics) return;
    switch (h) {
      case CalcHaptic.light:
        HapticFeedback.lightImpact();
      case CalcHaptic.medium:
        HapticFeedback.mediumImpact();
      case CalcHaptic.tick:
        HapticFeedback.selectionClick();
    }
  }

  Map<ShortcutActivator, VoidCallback> _bindings() {
    void key(CalcKey k) => _calc.press(k);
    return {
      for (var d = 0; d <= 9; d++)
        CharacterActivator('$d'): () => key(CalcKey.digit(d)),
      const CharacterActivator('+'): () => key(CalcKey.add),
      const CharacterActivator('-'): () => key(CalcKey.subtract),
      const CharacterActivator('*'): () => key(CalcKey.multiply),
      const CharacterActivator('/'): () => key(CalcKey.divide),
      const CharacterActivator('.'): () => key(CalcKey.decimal),
      const CharacterActivator(','): () => key(CalcKey.decimal),
      const CharacterActivator('%'): () => key(CalcKey.percent),
      const CharacterActivator('('): () => key(CalcKey.openParen),
      const CharacterActivator(')'): () => key(CalcKey.closeParen),
      const CharacterActivator('='): () => key(CalcKey.equals),
      const SingleActivator(LogicalKeyboardKey.enter): () =>
          key(CalcKey.equals),
      const SingleActivator(LogicalKeyboardKey.numpadEnter): () =>
          key(CalcKey.equals),
      const SingleActivator(LogicalKeyboardKey.backspace): () =>
          key(CalcKey.backspace),
      const SingleActivator(LogicalKeyboardKey.escape): _calc.clearAll,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final iconBrightness = isDark ? Brightness.light : Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: iconBrightness,
        statusBarBrightness: theme.brightness,
        systemNavigationBarColor: colors.background,
        systemNavigationBarDividerColor: colors.background,
        systemNavigationBarIconBrightness: iconBrightness,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: CallbackShortcuts(
            bindings: _bindings(),
            child: Focus(
              autofocus: true,
              child: Column(
                children: [
                  TopBar(
                    isDark: isDark,
                    onHistory: () => HistorySheet.show(context),
                    onSettings: () => SettingsSheet.show(context),
                    onToggleTheme: () {
                      _haptic(CalcHaptic.tick);
                      _settings.toggleTheme(theme.brightness);
                    },
                  ),
                  const Expanded(flex: 38, child: DisplayPanel()),
                  Container(height: 1, color: colors.divider),
                  const Expanded(flex: 62, child: Keypad()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
