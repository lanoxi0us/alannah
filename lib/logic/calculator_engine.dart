// Alannah — pure-Dart calculator engine.
//
// Tokenizer → shunting-yard parser → RPN evaluator, computed in exact
// rational arithmetic and normalised to a fixed number of significant digits
// after every operation. Results are returned as `Decimal`, so binary
// floating-point error (0.1 + 0.2 = 0.30000000000000004) can never occur.
//
// Canonical expression alphabet (what the controller stores):
//   digits  .  e (exponent, answers only)
//   +  -  *  /      binary operators ('-' is unary where an operand is expected)
//   %  ²            postfix percent and square
//   √               prefix square root
//   (  )  π
// The display symbols × ÷ − are also accepted.

import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';

/// Error categories surfaced to the user.
enum CalcError { divideByZero, overflow, invalid }

extension CalcErrorMessage on CalcError {
  String get message => switch (this) {
        CalcError.divideByZero => 'Cannot divide by 0',
        CalcError.overflow => 'Number too large',
        CalcError.invalid => 'Invalid expression',
      };
}

/// Result of evaluating an expression.
sealed class CalcResult {
  const CalcResult();
}

final class CalcSuccess extends CalcResult {
  CalcSuccess(this.value, [String? literal])
      : literal = literal ?? CalculatorEngine.toAnswerLiteral(value);

  /// The result, rounded to [CalculatorEngine.resultDigits].
  final Decimal value;

  /// Full working-precision literal, used when the result is carried into the
  /// next calculation so that 1 ÷ 3 = then × 3 = gives exactly 1.
  final String literal;

  @override
  String toString() => 'CalcSuccess($value)';
}

final class CalcFailure extends CalcResult {
  const CalcFailure(this.error);
  final CalcError error;

  @override
  String toString() => 'CalcFailure($error)';
}

class CalcException implements Exception {
  const CalcException(this.error);
  final CalcError error;

  @override
  String toString() => 'CalcException($error)';
}

final BigInt _ten = BigInt.from(10);
final BigInt _two = BigInt.two;
final Rational _zero = Rational(BigInt.zero);
final Rational _hundred = Rational(BigInt.from(100));

BigInt _pow10(int n) => _ten.pow(n);

bool _isZero(Rational r) => r.numerator == BigInt.zero;
bool _isNegative(Rational r) => r.signum < 0;

/// A number rounded to a fixed count of significant digits:
/// value = ±d.ddd… × 10^[exponent].
class SignificantDigits {
  const SignificantDigits({
    required this.negative,
    required this.digits,
    required this.exponent,
  });

  static const SignificantDigits zero =
      SignificantDigits(negative: false, digits: '0', exponent: 0);

  final bool negative;

  /// Significant digits without leading or trailing zeros ("0" for zero).
  final String digits;

  /// Power of ten of the first digit.
  final int exponent;

  bool get isZero => digits == '0';

  /// Plain positional notation, e.g. "-1234.5" or "0.00012". Never "-0".
  String toPlainString() {
    if (isZero) return '0';
    final buffer = StringBuffer(negative ? '-' : '');
    if (exponent >= 0) {
      final intLength = exponent + 1;
      if (digits.length <= intLength) {
        buffer
          ..write(digits)
          ..write('0' * (intLength - digits.length));
      } else {
        buffer
          ..write(digits.substring(0, intLength))
          ..write('.')
          ..write(digits.substring(intLength));
      }
    } else {
      buffer
        ..write('0.')
        ..write('0' * (-exponent - 1))
        ..write(digits);
    }
    return buffer.toString();
  }

  /// Scientific notation with every stored digit, e.g. "1.234568e15".
  String toScientificString() {
    if (isZero) return '0';
    final mantissa =
        digits.length == 1 ? digits : '${digits[0]}.${digits.substring(1)}';
    return '${negative ? '-' : ''}${mantissa}e$exponent';
  }

  Rational toRational() {
    if (isZero) return _zero;
    var mantissa = BigInt.parse(digits);
    if (negative) mantissa = -mantissa;
    final power = exponent - (digits.length - 1);
    return power >= 0
        ? Rational(mantissa * _pow10(power))
        : Rational(mantissa, _pow10(-power));
  }
}

/// Rounds [value] half-away-from-zero to [significant] significant digits.
SignificantDigits roundToSignificant(Rational value, int significant) {
  assert(significant > 0);
  var n = value.numerator;
  var d = value.denominator;
  if (n == BigInt.zero) return SignificantDigits.zero;
  if (d.isNegative) {
    n = -n;
    d = -d;
  }
  final negative = n.isNegative;
  n = n.abs();

  // Find e such that 10^e <= n/d < 10^(e+1).
  var e = n.toString().length - d.toString().length;
  final atLeast = e >= 0 ? n >= d * _pow10(e) : n * _pow10(-e) >= d;
  if (!atLeast) e -= 1;

  final shift = significant - 1 - e;
  var scaledNum = n;
  var scaledDen = d;
  if (shift >= 0) {
    scaledNum = n * _pow10(shift);
  } else {
    scaledDen = d * _pow10(-shift);
  }
  var q = (scaledNum * _two + scaledDen) ~/ (scaledDen * _two);
  var exponent = e;
  if (q.toString().length > significant) {
    // Rounding carried into a new digit (e.g. 9.99… → 10.0…).
    q = q ~/ _ten;
    exponent += 1;
  }
  var digits = q.toString().replaceFirst(RegExp(r'0+$'), '');
  if (digits.isEmpty) digits = '0';
  return SignificantDigits(
      negative: negative, digits: digits, exponent: exponent);
}

final RegExp _literalPattern =
    RegExp(r'^(\d*)(?:\.(\d*))?(?:[eE]([+-]?\d+))?$');

/// Parses an unsigned numeric literal ("12", "0.5", "5.", "1.2e-7").
Rational? parseNumberLiteral(String literal) {
  final match = _literalPattern.firstMatch(literal);
  if (match == null) return null;
  final intPart = match.group(1) ?? '';
  final fracPart = match.group(2) ?? '';
  if (intPart.isEmpty && fracPart.isEmpty) return null;
  final exponentText = match.group(3);
  final exponent = exponentText == null ? 0 : int.tryParse(exponentText);
  if (exponent == null || exponent.abs() > 10000) return null;
  final mantissa = BigInt.parse('$intPart$fracPart');
  final power = exponent - fracPart.length;
  return power >= 0
      ? Rational(mantissa * _pow10(power))
      : Rational(mantissa, _pow10(-power));
}

enum _TokenType {
  number,
  plus,
  minus,
  times,
  divide,
  percent,
  square,
  sqrt,
  leftParen,
  rightParen,
}

class _Token {
  const _Token(this.type, [this.value]);
  final _TokenType type;
  final Rational? value;
}

enum _Op { add, subtract, multiply, divide, negate, sqrt, percent, square, leftParen }

sealed class _RpnItem {
  const _RpnItem();
}

final class _RpnNumber extends _RpnItem {
  const _RpnNumber(this.value);
  final Rational value;
}

final class _RpnOp extends _RpnItem {
  const _RpnOp(this.op);
  final _Op op;
}

class _Value {
  const _Value(this.value, {this.isPercent = false});

  /// Already divided by 100 when [isPercent] is true.
  final Rational value;
  final bool isPercent;
}

bool _isDigit(String c) {
  final code = c.codeUnitAt(0);
  return code >= 0x30 && code <= 0x39;
}

/// Pure, UI-free calculator engine.
class CalculatorEngine {
  const CalculatorEngine();

  /// Significant digits kept between operations.
  static const int workingDigits = 34;

  /// Significant digits kept in a final result.
  static const int resultDigits = 30;

  /// Results with |x| > 10^[maxExponent] are rejected as too large.
  static const int maxExponent = 100;

  /// Values smaller than 10^-[underflowExponent] collapse to zero.
  static const int underflowExponent = 300;

  static final Rational _pi =
      parseNumberLiteral('3.14159265358979323846264338327950288')!;

  /// Evaluates [expression]. Never throws.
  CalcResult evaluate(String expression) {
    try {
      final tokens = _tokenize(expression);
      final rpn = _toRpn(tokens);
      final value = _evaluateRpn(rpn);
      final rounded = roundToSignificant(value, resultDigits);
      final working = roundToSignificant(value, workingDigits);
      return CalcSuccess(
        Decimal.parse(rounded.toPlainString()),
        _literalOf(working),
      );
    } on CalcException catch (e) {
      return CalcFailure(e.error);
    } catch (_) {
      return const CalcFailure(CalcError.invalid);
    }
  }

  /// A compact literal that re-enters an expression without losing precision.
  static String toAnswerLiteral(Decimal value) =>
      _literalOf(roundToSignificant(value.toRational(), workingDigits));

  static String _literalOf(SignificantDigits sd) {
    final plain = sd.toPlainString();
    return plain.length <= 40 ? plain : sd.toScientificString();
  }

  /// Parses a signed literal ("-12.5", "1.2e-7") into a [Decimal].
  static Decimal? decimalFromLiteral(String literal) {
    var text = literal.trim();
    var negative = false;
    if (text.startsWith('-')) {
      negative = true;
      text = text.substring(1);
    }
    final r = parseNumberLiteral(text);
    if (r == null) return null;
    final sd = roundToSignificant(negative ? -r : r, resultDigits);
    return Decimal.parse(sd.toPlainString());
  }

  // ---------------------------------------------------------------- tokenizer

  List<_Token> _tokenize(String input) {
    final tokens = <_Token>[];
    var i = 0;
    while (i < input.length) {
      final c = input[i];
      if (c == ' ') {
        i++;
        continue;
      }
      if (_isDigit(c) || c == '.') {
        final start = i;
        while (i < input.length && (_isDigit(input[i]) || input[i] == '.')) {
          i++;
        }
        if (i < input.length && (input[i] == 'e' || input[i] == 'E')) {
          var j = i + 1;
          if (j < input.length && (input[j] == '+' || input[j] == '-')) j++;
          if (j < input.length && _isDigit(input[j])) {
            i = j;
            while (i < input.length && _isDigit(input[i])) {
              i++;
            }
          }
        }
        final value = parseNumberLiteral(input.substring(start, i));
        if (value == null) throw const CalcException(CalcError.invalid);
        tokens.add(_Token(_TokenType.number, _normalize(value)));
        continue;
      }
      final type = switch (c) {
        '+' => _TokenType.plus,
        '-' || '\u2212' => _TokenType.minus,
        '*' || '\u00D7' => _TokenType.times,
        '/' || '\u00F7' => _TokenType.divide,
        '%' => _TokenType.percent,
        '\u00B2' => _TokenType.square,
        '\u221A' => _TokenType.sqrt,
        '(' => _TokenType.leftParen,
        ')' => _TokenType.rightParen,
        '\u03C0' => _TokenType.number,
        _ => throw const CalcException(CalcError.invalid),
      };
      tokens.add(type == _TokenType.number
          ? _Token(_TokenType.number, _pi)
          : _Token(type));
      i++;
    }
    return tokens;
  }

  // ------------------------------------------------------------ shunting-yard

  static int _precedence(_Op op) => switch (op) {
        _Op.add || _Op.subtract => 1,
        _Op.multiply || _Op.divide => 2,
        _Op.negate || _Op.sqrt => 3,
        _ => 0,
      };

  List<_RpnItem> _toRpn(List<_Token> tokens) {
    if (tokens.isEmpty) throw const CalcException(CalcError.invalid);
    final output = <_RpnItem>[];
    final stack = <_Op>[];
    var expectOperand = true;

    void pushBinary(_Op op) {
      while (stack.isNotEmpty &&
          stack.last != _Op.leftParen &&
          _precedence(stack.last) >= _precedence(op)) {
        output.add(_RpnOp(stack.removeLast()));
      }
      stack.add(op);
    }

    for (final token in tokens) {
      switch (token.type) {
        case _TokenType.number:
          if (!expectOperand) throw const CalcException(CalcError.invalid);
          output.add(_RpnNumber(token.value!));
          expectOperand = false;
        case _TokenType.leftParen:
          if (!expectOperand) throw const CalcException(CalcError.invalid);
          stack.add(_Op.leftParen);
        case _TokenType.rightParen:
          if (expectOperand) throw const CalcException(CalcError.invalid);
          while (stack.isNotEmpty && stack.last != _Op.leftParen) {
            output.add(_RpnOp(stack.removeLast()));
          }
          if (stack.isEmpty) throw const CalcException(CalcError.invalid);
          stack.removeLast();
          expectOperand = false;
        case _TokenType.plus:
          if (expectOperand) break; // unary plus is a no-op
          pushBinary(_Op.add);
          expectOperand = true;
        case _TokenType.minus:
          if (expectOperand) {
            stack.add(_Op.negate);
          } else {
            pushBinary(_Op.subtract);
            expectOperand = true;
          }
        case _TokenType.times:
          if (expectOperand) throw const CalcException(CalcError.invalid);
          pushBinary(_Op.multiply);
          expectOperand = true;
        case _TokenType.divide:
          if (expectOperand) throw const CalcException(CalcError.invalid);
          pushBinary(_Op.divide);
          expectOperand = true;
        case _TokenType.sqrt:
          if (!expectOperand) throw const CalcException(CalcError.invalid);
          stack.add(_Op.sqrt);
        case _TokenType.percent:
          if (expectOperand) throw const CalcException(CalcError.invalid);
          output.add(const _RpnOp(_Op.percent));
        case _TokenType.square:
          if (expectOperand) throw const CalcException(CalcError.invalid);
          output.add(const _RpnOp(_Op.square));
      }
    }
    if (expectOperand) throw const CalcException(CalcError.invalid);
    while (stack.isNotEmpty) {
      final op = stack.removeLast();
      if (op == _Op.leftParen) throw const CalcException(CalcError.invalid);
      output.add(_RpnOp(op));
    }
    return output;
  }

  // ---------------------------------------------------------------- evaluator

  Rational _evaluateRpn(List<_RpnItem> rpn) {
    final stack = <_Value>[];

    _Value pop() {
      if (stack.isEmpty) throw const CalcException(CalcError.invalid);
      return stack.removeLast();
    }

    for (final item in rpn) {
      switch (item) {
        case _RpnNumber(:final value):
          stack.add(_Value(value));
        case _RpnOp(:final op):
          switch (op) {
            case _Op.negate:
              final a = pop();
              stack.add(_Value(-a.value, isPercent: a.isPercent));
            case _Op.sqrt:
              final a = pop();
              if (_isNegative(a.value)) {
                throw const CalcException(CalcError.invalid);
              }
              stack.add(_Value(_sqrt(a.value)));
            case _Op.square:
              final a = pop();
              stack.add(_Value(_normalize(a.value * a.value)));
            case _Op.percent:
              final a = pop();
              stack.add(_Value(_normalize(a.value / _hundred), isPercent: true));
            case _Op.add:
            case _Op.subtract:
              final b = pop();
              final a = pop();
              // "200 + 10%" means 200 + (10% of 200).
              final delta = b.isPercent ? a.value * b.value : b.value;
              stack.add(_Value(_normalize(
                  op == _Op.add ? a.value + delta : a.value - delta)));
            case _Op.multiply:
              final b = pop();
              final a = pop();
              stack.add(_Value(_normalize(a.value * b.value)));
            case _Op.divide:
              final b = pop();
              final a = pop();
              if (_isZero(b.value)) {
                throw const CalcException(CalcError.divideByZero);
              }
              stack.add(_Value(_normalize(a.value / b.value)));
            case _Op.leftParen:
              throw const CalcException(CalcError.invalid);
          }
      }
    }
    if (stack.length != 1) throw const CalcException(CalcError.invalid);
    return stack.single.value;
  }

  /// Rounds to [workingDigits] and enforces the overflow / underflow limits.
  static Rational _normalize(Rational value) {
    if (_isZero(value)) return value;
    final sd = roundToSignificant(value, workingDigits);
    if (sd.exponent > maxExponent ||
        (sd.exponent == maxExponent && sd.digits != '1')) {
      throw const CalcException(CalcError.overflow);
    }
    if (sd.exponent < -underflowExponent) return _zero;
    return sd.toRational();
  }

  /// Square root via exact integer square root with 40 guard digits.
  static Rational _sqrt(Rational value) {
    if (_isZero(value)) return value;
    const guard = 40;
    final n = value.numerator;
    final d = value.denominator;
    final root = _integerSqrt(n * d * _pow10(2 * guard));
    return _normalize(Rational(root, d * _pow10(guard)));
  }

  static BigInt _integerSqrt(BigInt n) {
    if (n < _two) return n;
    var x = BigInt.one << ((n.bitLength + 1) ~/ 2);
    while (true) {
      final y = (x + n ~/ x) >> 1;
      if (y >= x) return x;
      x = y;
    }
  }
}
