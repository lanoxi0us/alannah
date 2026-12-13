// Input rules, AC/C, repeat-equals, live preview, history and the easter egg.
//
// The expression is stored in a canonical ASCII form (see calculator_engine)
// and only converted to display symbols by NumberFormatter.

import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../data/history_repository.dart';
import '../models/history_entry.dart';
import 'calculator_engine.dart';
import 'number_formatter.dart';

enum CalcKey {
  digit0,
  digit1,
  digit2,
  digit3,
  digit4,
  digit5,
  digit6,
  digit7,
  digit8,
  digit9,
  decimal,
  add,
  subtract,
  multiply,
  divide,
  percent,
  toggleSign,
  backspace,
  clear,
  equals,
  openParen,
  closeParen,
  sqrt,
  square,
  pi;

  static CalcKey digit(int value) {
    assert(value >= 0 && value <= 9);
    return CalcKey.values[value];
  }

  bool get isDigit => index <= 9;
}

enum CalcHaptic { light, medium, tick }

class _NumberSpan {
  const _NumberSpan(this.start, this.text, {required this.wrapped});

  /// Start index of the whole unit, including a "(-" wrapper.
  final int start;

  /// The bare literal.
  final String text;

  /// True when the unit is written as "(-text)".
  final bool wrapped;
}

class CalculatorController extends ChangeNotifier {
  CalculatorController({
    HistoryRepository? history,
    NumberFormatter? formatter,
    CalculatorEngine engine = const CalculatorEngine(),
  })  : _historyRepository = history,
        formatter = formatter ?? NumberFormatter(),
        _engine = engine,
        _history = history?.load() ?? <HistoryEntry>[];

  static const int maxLength = 100;
  static const int maxDigitsPerNumber = NumberFormatter.maxTypedDigits;
  static final Decimal _easterEggValue = Decimal.fromInt(143);

  final HistoryRepository? _historyRepository;
  final CalculatorEngine _engine;
  final NumberFormatter formatter;

  /// Called for haptic feedback; the UI decides whether haptics are enabled.
  void Function(CalcHaptic haptic)? onHaptic;

  String _expr = '';
  String _evaluatedExpr = '';
  Decimal? _result;
  CalcError? _error;
  bool _justEvaluated = false;
  String? _repeatOp;
  String? _repeatOperand;
  String? _preview;
  bool _easterEgg = false;
  int _easterEggPulses = 0;
  int _evaluationCount = 0;
  final List<HistoryEntry> _history;

  // ------------------------------------------------------------------ getters

  /// Canonical expression currently being edited.
  String get expression => _expr;
  Decimal? get result => _justEvaluated ? _result : null;
  CalcError? get error => _error;
  bool get isEvaluated => _justEvaluated;
  bool get hasError => _error != null;
  bool get easterEgg => _easterEgg;
  int get easterEggPulses => _easterEggPulses;
  int get evaluationCount => _evaluationCount;
  String? get preview => _preview;
  List<HistoryEntry> get history => List.unmodifiable(_history);

  bool get showAllClear => _expr.isEmpty || _justEvaluated || _error != null;
  String get clearLabel => showAllClear ? 'AC' : 'C';

  String get expressionText => formatter.formatExpression(
      (_justEvaluated || _error != null) ? _evaluatedExpr : _expr);

  String get resultText {
    if (_error != null) return _error!.message;
    if (_justEvaluated && _result != null) {
      return formatter.formatResult(_result!);
    }
    return _preview ?? '';
  }

  /// Text to put on the clipboard for the visible result, if any.
  String? get clipboardText {
    if (_error != null) return null;
    if (_justEvaluated && _result != null) {
      return formatter.formatForClipboard(_result!);
    }
    final previewValue = _previewValue();
    return previewValue == null
        ? null
        : formatter.formatForClipboard(previewValue);
  }

  // --------------------------------------------------------------- public API

  void press(CalcKey key) {
    _easterEgg = false;
    final accepted = switch (key) {
      CalcKey.decimal => _decimal(),
      CalcKey.add => _operator('+'),
      CalcKey.subtract => _operator('-'),
      CalcKey.multiply => _operator('*'),
      CalcKey.divide => _operator('/'),
      CalcKey.percent => _postfix('%'),
      CalcKey.square => _postfix('\u00B2'),
      CalcKey.toggleSign => _toggleSign(),
      CalcKey.backspace => _backspace(),
      CalcKey.clear => _clear(),
      CalcKey.equals => _equals(),
      CalcKey.openParen => _openParen(),
      CalcKey.closeParen => _closeParen(),
      CalcKey.sqrt => _sqrt(),
      CalcKey.pi => _pi(),
      _ => _digit(key.index),
    };
    if (!accepted) {
      _haptic(CalcHaptic.tick);
    } else if (key == CalcKey.equals ||
        (key == CalcKey.clear && _expr.isEmpty)) {
      _haptic(CalcHaptic.medium);
    } else {
      _haptic(CalcHaptic.light);
    }
    _afterInput();
  }

  /// Long-press on delete: clear everything.
  void clearAll() {
    _easterEgg = false;
    _resetAll();
    _haptic(CalcHaptic.medium);
    _afterInput();
  }

  /// Inserts [value] into the calculation (history tap, paste).
  bool insertValue(Decimal value) {
    _easterEgg = false;
    final literal = CalculatorEngine.toAnswerLiteral(value);
    final negative = literal.startsWith('-');
    final bare = negative ? literal.substring(1) : literal;
    String candidate;
    if (_error != null || _justEvaluated || _expr.isEmpty) {
      candidate = literal;
      _resetAll();
    } else {
      final span = _currentNumber();
      final base = span != null ? _expr.substring(0, span.start) : _expr;
      final cleaned = base.endsWith('.') ? base.substring(0, base.length - 1) : base;
      final last = cleaned.isEmpty ? '' : cleaned[cleaned.length - 1];
      final insert = negative && cleaned.isNotEmpty && last != '(' ? '(-$bare)' : literal;
      final needsTimes = cleaned.isNotEmpty && _endsOperand(cleaned);
      candidate = '$cleaned${needsTimes ? '*' : ''}$insert';
    }
    if (candidate.length > maxLength) {
      _haptic(CalcHaptic.tick);
      notifyListeners();
      return false;
    }
    _expr = candidate;
    _haptic(CalcHaptic.light);
    _afterInput();
    return true;
  }

  /// Pastes a number from text. Returns false when the text is not a number.
  bool pasteText(String text) {
    final value = formatter.parseUserNumber(text);
    if (value == null) {
      _haptic(CalcHaptic.tick);
      return false;
    }
    return insertValue(value);
  }

  void useHistoryEntry(HistoryEntry entry) {
    final value = CalculatorEngine.decimalFromLiteral(entry.result);
    if (value != null) insertValue(value);
  }

  Future<void> clearHistory() async {
    _history.clear();
    notifyListeners();
    await _historyRepository?.clear();
  }

  Decimal? decimalForEntry(HistoryEntry entry) =>
      CalculatorEngine.decimalFromLiteral(entry.result);

  // ---------------------------------------------------------- input handlers

  bool _digit(int value) {
    if (_error != null || _justEvaluated) _resetAll();
    final d = '$value';
    final span = _currentNumber();
    String candidate;
    if (span != null) {
      if (NumberFormatter.isAnswerLiteral(span.text)) {
        candidate = _expr.substring(0, span.start) + d;
      } else if (span.text.replaceAll('.', '').length >= maxDigitsPerNumber) {
        return false;
      } else if (span.text == '0') {
        if (d == '0') return true; // no leading zeros
        candidate = _replaceSpanLiteral(span, d);
      } else {
        candidate = _replaceSpanLiteral(span, span.text + d);
      }
    } else {
      candidate = _expr + (_endsOperand(_expr) ? '*' : '') + d;
    }
    return _commit(candidate);
  }

  bool _decimal() {
    if (_error != null || _justEvaluated) _resetAll();
    final span = _currentNumber();
    String candidate;
    if (span != null) {
      if (NumberFormatter.isAnswerLiteral(span.text)) {
        candidate = '${_expr.substring(0, span.start)}0.';
      } else if (span.text.contains('.')) {
        return false; // one decimal point per number
      } else {
        candidate = _replaceSpanLiteral(span, '${span.text}.');
      }
    } else {
      candidate = '$_expr${_endsOperand(_expr) ? '*' : ''}0.';
    }
    return _commit(candidate);
  }

  bool _operator(String op) {
    if (_error != null) _resetAll();
    if (_justEvaluated) _justEvaluated = false;
    var s = _stripTrailingDot(_expr);
    if (s.isEmpty) {
      return op == '-' ? _commit('-') : false;
    }
    final last = s[s.length - 1];
    if ('+-*/'.contains(last)) {
      if (op == '-' && (last == '*' || last == '/')) {
        return _commit('$s-'); // unary minus after × or ÷
      }
      while (s.isNotEmpty && '+-*/'.contains(s[s.length - 1])) {
        s = s.substring(0, s.length - 1);
      }
      if (s.isEmpty || s.endsWith('(') || s.endsWith('\u221A')) {
        return op == '-' ? _commit('$s-') : false;
      }
      return _commit('$s$op');
    }
    if (last == '(' || last == '\u221A') {
      return op == '-' ? _commit('$s-') : false;
    }
    return _commit('$s$op');
  }

  bool _postfix(String symbol) {
    if (_error != null) return false;
    if (_justEvaluated) _justEvaluated = false;
    final s = _stripTrailingDot(_expr);
    if (s.isEmpty) return false;
    final last = s[s.length - 1];
    final allowed = _isDigit(last) ||
        last == ')' ||
        last == '\u03C0' ||
        last == '\u00B2' ||
        (symbol == '\u00B2' && last == '%');
    if (!allowed) return false;
    return _commit('$s$symbol');
  }

  bool _toggleSign() {
    if (_error != null) return false;
    if (_justEvaluated) _justEvaluated = false;
    final s = _expr;
    if (s.isEmpty) return _commit('-');
    if (s == '-') return _commit('');
    final span = _currentNumber();
    if (span == null) {
      final i = s.length - 1;
      if (s[i] == '-' && _isUnaryMinusAt(s, i)) {
        return _commit(s.substring(0, i));
      }
      return false;
    }
    final value = parseNumberLiteral(span.text);
    if (value == null || value.numerator == BigInt.zero) {
      return false; // never produce −0
    }
    if (span.wrapped) {
      return _commit(_expr.substring(0, span.start) + span.text);
    }
    final minusIndex = span.start - 1;
    if (minusIndex >= 0 && s[minusIndex] == '-' && _isUnaryMinusAt(s, minusIndex)) {
      return _commit(s.substring(0, minusIndex) + span.text);
    }
    return _commit('${s.substring(0, span.start)}(-${span.text})');
  }

  bool _backspace() {
    if (_error != null || _justEvaluated) {
      _resetAll();
      return true;
    }
    if (_expr.isEmpty) return false;
    final span = _currentNumber();
    if (span != null && NumberFormatter.isAnswerLiteral(span.text)) {
      return _commit(_expr.substring(0, span.start));
    }
    if (span != null && span.wrapped) {
      final inner = span.text.substring(0, span.text.length - 1);
      return _commit(inner.isEmpty
          ? _expr.substring(0, span.start)
          : '${_expr.substring(0, span.start)}(-$inner)');
    }
    return _commit(_expr.substring(0, _expr.length - 1));
  }

  bool _clear() {
    if (showAllClear) {
      _resetAll();
      return true;
    }
    final span = _currentNumber();
    if (span == null) {
      _resetAll();
      return true;
    }
    var start = span.start;
    if (!span.wrapped &&
        start > 0 &&
        _expr[start - 1] == '-' &&
        _isUnaryMinusAt(_expr, start - 1)) {
      start -= 1;
    }
    return _commit(_expr.substring(0, start));
  }

  bool _openParen() {
    if (_error != null || _justEvaluated) _resetAll();
    final s = _stripTrailingDot(_expr);
    return _commit('$s${_endsOperand(s) ? '*' : ''}(');
  }

  bool _closeParen() {
    if (_error != null || _justEvaluated) return false;
    final s = _stripTrailingDot(_expr);
    final open = '('.allMatches(s).length;
    final close = ')'.allMatches(s).length;
    if (open <= close || !_endsOperand(s)) return false;
    return _commit('$s)');
  }

  bool _sqrt() {
    if (_error != null) _resetAll();
    if (_justEvaluated) {
      final answer = _expr;
      _resetAll();
      return _commit('\u221A$answer');
    }
    final s = _stripTrailingDot(_expr);
    return _commit('$s${_endsOperand(s) ? '*' : ''}\u221A');
  }

  bool _pi() {
    if (_error != null || _justEvaluated) _resetAll();
    final s = _stripTrailingDot(_expr);
    return _commit('$s${_endsOperand(s) ? '*' : ''}\u03C0');
  }

  bool _equals() {
    if (_error != null) return false;
    String toEvaluate;
    final repeating = _justEvaluated;
    if (repeating) {
      if (_repeatOp == null || _repeatOperand == null) return false;
      toEvaluate = '$_expr$_repeatOp$_repeatOperand';
    } else {
      if (_expr.isEmpty) return false;
      toEvaluate = _autoClose(_stripTrailingDot(_expr));
    }

    final outcome = _engine.evaluate(toEvaluate);
    switch (outcome) {
      case CalcSuccess(:final value, :final literal):
        _evaluatedExpr = toEvaluate;
        _result = value;
        _expr = literal;
        _justEvaluated = true;
        _error = null;
        if (!repeating) {
          final split = _splitLastBinary(toEvaluate);
          _repeatOp = split?.$1;
          _repeatOperand = split?.$2;
        }
        _evaluationCount++;
        if (value == _easterEggValue) {
          _easterEgg = true;
          _easterEggPulses++;
        }
        _recordHistory(toEvaluate, _expr);
      case CalcFailure(:final error):
        _evaluatedExpr = toEvaluate;
        _error = error;
        _justEvaluated = false;
        _result = null;
        _evaluationCount++;
    }
    return true;
  }

  // ----------------------------------------------------------------- helpers

  void _haptic(CalcHaptic haptic) => onHaptic?.call(haptic);

  bool _commit(String candidate) {
    if (candidate.length > maxLength) return false;
    _expr = candidate;
    return true;
  }

  void _resetAll() {
    _expr = '';
    _evaluatedExpr = '';
    _result = null;
    _error = null;
    _justEvaluated = false;
    _repeatOp = null;
    _repeatOperand = null;
    _preview = null;
  }

  void _afterInput() {
    _preview = null;
    final value = _previewValue();
    if (value != null) {
      final text = formatter.formatResult(value);
      if (text != formatter.formatExpression(_expr)) _preview = text;
    }
    notifyListeners();
  }

  Decimal? _previewValue() {
    if (_justEvaluated || _error != null || _expr.isEmpty) return null;
    if (_isPlainLiteral(_expr)) return null;
    final outcome = _engine.evaluate(_autoClose(_stripTrailingDot(_expr)));
    return outcome is CalcSuccess ? outcome.value : null;
  }

  void _recordHistory(String evaluated, String resultLiteral) {
    if (_isPlainLiteral(evaluated)) return;
    _history.insert(
      0,
      HistoryEntry(
        expression: evaluated,
        result: resultLiteral,
        timestamp: DateTime.now(),
      ),
    );
    if (_history.length > HistoryRepository.maxEntries) {
      _history.removeRange(HistoryRepository.maxEntries, _history.length);
    }
    final repo = _historyRepository;
    if (repo != null) unawaited(repo.save(_history));
  }

  static final RegExp _plainLiteral = RegExp(r'^-?[0-9.]+(e[+-]?[0-9]+)?$');
  static final RegExp _wrappedNumber =
      RegExp(r'\(-([0-9.]+(?:e[+-]?[0-9]+)?)\)$');

  static bool _isPlainLiteral(String s) => _plainLiteral.hasMatch(s);

  static bool _isDigit(String c) {
    final code = c.codeUnitAt(0);
    return code >= 0x30 && code <= 0x39;
  }

  /// True when [s] ends with something a value can follow implicitly.
  static bool _endsOperand(String s) {
    if (s.isEmpty) return false;
    final c = s[s.length - 1];
    return _isDigit(c) ||
        c == '.' ||
        c == ')' ||
        c == '%' ||
        c == '\u00B2' ||
        c == '\u03C0';
  }

  static bool _isUnaryMinusAt(String s, int index) {
    if (index == 0) return true;
    final before = s[index - 1];
    return '+-*/(\u221A'.contains(before);
  }

  static String _stripTrailingDot(String s) =>
      s.endsWith('.') ? s.substring(0, s.length - 1) : s;

  static String _autoClose(String s) {
    final missing = '('.allMatches(s).length - ')'.allMatches(s).length;
    return missing > 0 ? s + ')' * missing : s;
  }

  _NumberSpan? _currentNumber() {
    final s = _expr;
    if (s.isEmpty) return null;
    final wrapped = _wrappedNumber.firstMatch(s);
    if (wrapped != null) {
      return _NumberSpan(wrapped.start, wrapped.group(1)!, wrapped: true);
    }
    var i = s.length;
    while (i > 0) {
      final c = s[i - 1];
      if (_isDigit(c) || c == '.' || c == 'e') {
        i--;
        continue;
      }
      if ((c == '+' || c == '-') && i >= 2 && s[i - 2] == 'e') {
        i--;
        continue;
      }
      break;
    }
    if (i == s.length) return null;
    return _NumberSpan(i, s.substring(i), wrapped: false);
  }

  String _replaceSpanLiteral(_NumberSpan span, String literal) {
    final head = _expr.substring(0, span.start);
    return span.wrapped ? '$head(-$literal)' : '$head$literal';
  }

  /// Splits "a op b" at the last top-level binary operator.
  static (String, String)? _splitLastBinary(String s) {
    var depth = 0;
    for (var i = s.length - 1; i > 0; i--) {
      final c = s[i];
      if (c == ')') {
        depth++;
      } else if (c == '(') {
        depth--;
      } else if (depth == 0 && '+-*/'.contains(c)) {
        final before = s[i - 1];
        if ((c == '+' || c == '-') && before == 'e') continue;
        final operandEnd = _isDigit(before) ||
            before == '.' ||
            before == ')' ||
            before == '%' ||
            before == '\u00B2' ||
            before == '\u03C0';
        if (!operandEnd) continue;
        final operand = s.substring(i + 1);
        return operand.isEmpty ? null : (c, operand);
      }
    }
    return null;
  }
}
