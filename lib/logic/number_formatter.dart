// Locale-aware display formatting for results and in-progress expressions.
//
// Separators come from intl's NumberFormat symbols for the device locale.
// Digits are grouped by hand on the exact digit string, so no value ever
// passes through a binary double on its way to the screen.

import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';
import 'package:rational/rational.dart';

import 'calculator_engine.dart';

class NumberFormatter {
  NumberFormatter([String? locale]) {
    setLocale(locale);
  }

  /// Maximum significant digits shown for a result.
  static const int maxDisplayDigits = 12;

  /// Significant digits in a scientific-notation mantissa.
  static const int scientificDigits = 7;

  /// Results below 10^-[smallExponent] switch to scientific notation.
  static const int smallExponent = 9;

  /// Typed numbers with more digits than this are treated as answers.
  static const int maxTypedDigits = 15;

  /// U+2212 MINUS SIGN, used for every minus shown on screen.
  static const String minus = '\u2212';

  String _decimalSeparator = '.';
  String _groupSeparator = ',';
  String _locale = 'en_US';

  String get decimalSeparator => _decimalSeparator;
  String get groupSeparator => _groupSeparator;
  String get locale => _locale;

  void setLocale(String? locale) {
    String resolved;
    try {
      resolved = Intl.verifiedLocale(
            locale ?? 'en_US',
            NumberFormat.localeExists,
            onFailure: (_) => 'en_US',
          ) ??
          'en_US';
    } catch (_) {
      resolved = 'en_US';
    }
    try {
      final symbols = NumberFormat.decimalPattern(resolved).symbols;
      _decimalSeparator = symbols.DECIMAL_SEP;
      _groupSeparator = symbols.GROUP_SEP;
      _locale = resolved;
    } catch (_) {
      _decimalSeparator = '.';
      _groupSeparator = ',';
      _locale = 'en_US';
    }
    if (_decimalSeparator == _groupSeparator) _groupSeparator = '';
  }

  /// Formats a calculation result for display.
  String formatResult(Decimal value) => _formatRational(value.toRational());

  /// Formats a result for the clipboard: no grouping, ASCII minus.
  String formatForClipboard(Decimal value) {
    var text = formatResult(value).replaceAll(minus, '-');
    if (_groupSeparator.isNotEmpty) text = text.replaceAll(_groupSeparator, '');
    return text;
  }

  String _formatRational(Rational value) {
    final sd = roundToSignificant(value, maxDisplayDigits);
    if (sd.isZero) return '0';
    if (sd.exponent >= maxDisplayDigits || sd.exponent < -smallExponent) {
      final sci = roundToSignificant(value, scientificDigits);
      final mantissa = sci.digits.length == 1
          ? sci.digits
          : '${sci.digits[0]}$_decimalSeparator${sci.digits.substring(1)}';
      final exponent = sci.exponent < 0
          ? '$minus${-sci.exponent}'
          : '${sci.exponent}';
      return '${sci.negative ? minus : ''}${mantissa}e$exponent';
    }
    final plain = sd.toPlainString();
    final negative = plain.startsWith('-');
    final unsigned = negative ? plain.substring(1) : plain;
    final dot = unsigned.indexOf('.');
    final intPart = dot < 0 ? unsigned : unsigned.substring(0, dot);
    final fracPart = dot < 0 ? null : unsigned.substring(dot + 1);
    final buffer = StringBuffer(negative ? minus : '')..write(_group(intPart));
    if (fracPart != null) {
      buffer
        ..write(_decimalSeparator)
        ..write(fracPart);
    }
    return buffer.toString();
  }

  /// Formats a literal exactly as typed ("1234.50" → "1,234.50", "7." → "7.").
  /// Long answers re-inserted into the expression are shown rounded.
  String formatLiteral(String literal) {
    if (isAnswerLiteral(literal)) {
      final value = parseNumberLiteral(literal);
      if (value != null) return _formatRational(value);
    }
    final dot = literal.indexOf('.');
    if (dot < 0) return _group(literal);
    return '${_group(literal.substring(0, dot))}'
        '$_decimalSeparator${literal.substring(dot + 1)}';
  }

  /// True for literals that came from a previous result rather than typing.
  static bool isAnswerLiteral(String literal) =>
      literal.contains('e') ||
      literal.replaceAll('.', '').length > maxTypedDigits;

  String _group(String digits) {
    if (digits.length <= 3 || _groupSeparator.isEmpty) return digits;
    final buffer = StringBuffer();
    final firstGroup = digits.length % 3;
    if (firstGroup > 0) buffer.write(digits.substring(0, firstGroup));
    for (var i = firstGroup; i < digits.length; i += 3) {
      if (buffer.isNotEmpty) buffer.write(_groupSeparator);
      buffer.write(digits.substring(i, i + 3));
    }
    return buffer.toString();
  }

  static bool _isDigit(String c) {
    final code = c.codeUnitAt(0);
    return code >= 0x30 && code <= 0x39;
  }

  static bool _endsOperand(String c) =>
      _isDigit(c) ||
      c == '.' ||
      c == ')' ||
      c == '%' ||
      c == '\u00B2' ||
      c == '\u03C0';

  /// Converts a canonical expression into its on-screen form.
  String formatExpression(String canonical) {
    final out = StringBuffer();
    var previous = '';
    var i = 0;
    while (i < canonical.length) {
      final c = canonical[i];
      if (_isDigit(c) || c == '.') {
        final start = i;
        while (i < canonical.length &&
            (_isDigit(canonical[i]) || canonical[i] == '.')) {
          i++;
        }
        if (i < canonical.length && canonical[i] == 'e') {
          var j = i + 1;
          if (j < canonical.length &&
              (canonical[j] == '+' || canonical[j] == '-')) {
            j++;
          }
          if (j < canonical.length && _isDigit(canonical[j])) {
            i = j;
            while (i < canonical.length && _isDigit(canonical[i])) {
              i++;
            }
          }
        }
        out.write(formatLiteral(canonical.substring(start, i)));
        previous = '0';
        continue;
      }
      switch (c) {
        case '+':
          out.write(' + ');
        case '*':
          out.write(' \u00D7 ');
        case '/':
          out.write(' \u00F7 ');
        case '-':
          final binary = previous.isNotEmpty && _endsOperand(previous);
          out.write(binary ? ' $minus ' : minus);
        default:
          out.write(c);
      }
      previous = c;
      i++;
    }
    return out.toString().replaceAll('  ', ' ').trim();
  }

  /// Parses user-supplied text (clipboard) into a number, or null.
  Decimal? parseUserNumber(String text) {
    var t = text.trim().replaceAll(RegExp(r'[\s\u00A0\u202F]'), '');
    if (_groupSeparator.isNotEmpty && _groupSeparator.trim().isNotEmpty) {
      t = t.replaceAll(_groupSeparator, '');
    }
    if (_decimalSeparator != '.') t = t.replaceAll(_decimalSeparator, '.');
    t = t.replaceAll(minus, '-');
    if (!RegExp(r'^-?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$').hasMatch(t)) {
      return null;
    }
    final value = CalculatorEngine.decimalFromLiteral(t.toLowerCase());
    if (value == null) return null;
    final limit = Decimal.fromBigInt(
        BigInt.from(10).pow(CalculatorEngine.maxExponent));
    if (value.abs() > limit) return null;
    return value;
  }
}
