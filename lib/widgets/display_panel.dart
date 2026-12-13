import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../logic/calculator_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'auto_size_result.dart';

/// Expression line above, result line below.
///
/// While typing, the expression is the main line and the live preview sits
/// under it, small and muted. On `=` the preview grows into the bright result
/// and the expression recedes to 22sp muted text.
class DisplayPanel extends StatelessWidget {
  const DisplayPanel({super.key});

  static const double _resultBoxHeight = 80;

  Future<void> _copy(BuildContext context, CalculatorController c) async {
    final text = c.clipboardText;
    if (text == null) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Copied'),
          duration: Duration(milliseconds: 1200),
        ),
      );
  }

  Future<void> _paste(CalculatorController c) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.trim().isEmpty) return;
    c.pasteText(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CalculatorController>();
    final colors = context.colors;
    final animationsOff = MediaQuery.disableAnimationsOf(context);
    final transition =
        animationsOff ? Duration.zero : const Duration(milliseconds: 220);
    final settled = c.isEvaluated || c.hasError;

    final expression = AutoSizeLine(
      text: c.expressionText,
      maxFontSize: settled ? 22 : 40,
      minFontSize: settled ? 22 : 24,
      color: settled ? colors.expressionText : colors.resultText,
      duration: transition,
    );

    final Widget result;
    if (c.hasError) {
      result = AutoSizeLine(
        text: c.resultText,
        maxFontSize: 28,
        minFontSize: 20,
        color: colors.error,
        fontFamily: AppFonts.ui,
        fontWeight: FontWeight.w500,
        duration: transition,
      );
    } else {
      result = AutoSizeLine(
        text: c.resultText,
        maxFontSize: c.isEvaluated ? 64 : 30,
        minFontSize: c.isEvaluated ? 32 : 20,
        color: c.isEvaluated ? colors.resultText : colors.expressionText,
        fontWeight: c.isEvaluated ? FontWeight.w500 : FontWeight.w400,
        duration: transition,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0).abs() > 300) {
          c.press(CalcKey.backspace);
        }
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.bottomRight,
                child: Semantics(
                  label: 'Expression',
                  value: c.expressionText,
                  hint: 'Long press to paste a number',
                  child: GestureDetector(
                    onLongPress: () => _paste(c),
                    child: expression,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: _resultBoxHeight,
              child: Align(
                alignment: Alignment.bottomRight,
                child: Semantics(
                  liveRegion: settled,
                  label: c.hasError ? 'Error' : 'Result',
                  value: c.resultText,
                  hint: 'Long press to copy',
                  child: GestureDetector(
                    onLongPress: () => _copy(context, c),
                    child: result,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 20,
              child: Align(
                alignment: Alignment.topRight,
                child: AnimatedOpacity(
                  opacity: c.easterEgg ? 1 : 0,
                  duration: animationsOff
                      ? Duration.zero
                      : const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  child: Text(
                    'made with care',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.muted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
