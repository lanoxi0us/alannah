import 'package:alannah/logic/calculator_controller.dart';
import 'package:alannah/logic/number_formatter.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

CalculatorController newController() =>
    CalculatorController(formatter: NumberFormatter('en_US'));

/// Types a sequence like "12+3=" using canonical key characters.
void type(CalculatorController c, String keys) {
  for (final ch in keys.split('')) {
    final key = switch (ch) {
      '.' => CalcKey.decimal,
      '+' => CalcKey.add,
      '-' => CalcKey.subtract,
      '*' => CalcKey.multiply,
      '/' => CalcKey.divide,
      '%' => CalcKey.percent,
      '=' => CalcKey.equals,
      '<' => CalcKey.backspace,
      'c' => CalcKey.clear,
      's' => CalcKey.toggleSign,
      '(' => CalcKey.openParen,
      ')' => CalcKey.closeParen,
      _ => CalcKey.digit(int.parse(ch)),
    };
    c.press(key);
  }
}

void main() {
  test('basic evaluation and result text', () {
    final c = newController();
    type(c, '0.1+0.2=');
    expect(c.result, Decimal.parse('0.3'));
    expect(c.resultText, '0.3');
    expect(c.expressionText, '0.1 + 0.2');
  });

  test('repeat equals repeats the last operation', () {
    final c = newController();
    type(c, '5+3=');
    expect(c.resultText, '8');
    type(c, '=');
    expect(c.resultText, '11');
    type(c, '=');
    expect(c.resultText, '14');
  });

  test('digit after = starts fresh, operator continues', () {
    final c = newController();
    type(c, '5+3=2');
    expect(c.expression, '2');
    type(c, '=');
    type(c, 'c');
    type(c, '5+3=*2=');
    expect(c.resultText, '16');
  });

  test('operator replacement', () {
    final c = newController();
    type(c, '5+*');
    expect(c.expression, '5*');
    type(c, '-');
    expect(c.expression, '5*-', reason: 'minus after × is unary');
    type(c, '+');
    expect(c.expression, '5+');
  });

  test('double decimal guard and leading dot', () {
    final c = newController();
    type(c, '.');
    expect(c.expression, '0.');
    type(c, '5.');
    expect(c.expression, '0.5');
  });

  test('leading zero guard', () {
    final c = newController();
    type(c, '007');
    expect(c.expression, '7');
    type(c, '+0.07');
    expect(c.expression, '7+0.07');
  });

  test('toggle sign wraps negatives and never makes -0', () {
    final c = newController();
    type(c, '5*3s');
    expect(c.expression, '5*(-3)');
    type(c, '4');
    expect(c.expression, '5*(-34)');
    type(c, 's');
    expect(c.expression, '5*34');
    final z = newController();
    type(z, '0s');
    expect(z.expression, '0');
    type(z, '=');
    expect(z.resultText, '0');
  });

  test('percent rules through the keypad', () {
    final c = newController();
    type(c, '200+10%=');
    expect(c.resultText, '220');
    type(c, 'c200*10%=');
    expect(c.resultText, '20');
    type(c, 'c50%=');
    expect(c.resultText, '0.5');
  });

  test('divide by zero shows an error, next digit starts fresh', () {
    final c = newController();
    type(c, '5/0=');
    expect(c.hasError, isTrue);
    expect(c.resultText, 'Cannot divide by 0');
    type(c, '7');
    expect(c.hasError, isFalse);
    expect(c.expression, '7');
  });

  test('AC / C switching', () {
    final c = newController();
    expect(c.clearLabel, 'AC');
    type(c, '12+34');
    expect(c.clearLabel, 'C');
    type(c, 'c');
    expect(c.expression, '12+');
    expect(c.clearLabel, 'C');
    type(c, '5=');
    expect(c.clearLabel, 'AC');
    type(c, 'c');
    expect(c.expression, '');
  });

  test('auto-closes parentheses on =', () {
    final c = newController();
    type(c, '2*(3+4=');
    expect(c.resultText, '14');
    type(c, 'c(2+3)*4=');
    expect(c.resultText, '20');
  });

  test('1 ÷ 3 = × 3 = gives exactly 1', () {
    final c = newController();
    type(c, '1/3=*3=');
    expect(c.resultText, '1');
    expect(c.result, Decimal.parse('1'));
  });

  test('live preview appears only for real calculations', () {
    final c = newController();
    type(c, '7');
    expect(c.preview, isNull);
    type(c, '+');
    expect(c.preview, isNull);
    type(c, '8');
    expect(c.preview, '15');
    type(c, '/0');
    expect(c.preview, isNull, reason: 'errors are never previewed');
  });

  test('max length is enforced', () {
    final c = newController();
    for (var i = 0; i < 80; i++) {
      type(c, '1+');
    }
    expect(c.expression.length <= CalculatorController.maxLength, isTrue);
  });

  test('143 easter egg flag', () {
    final c = newController();
    type(c, '140+3=');
    expect(c.easterEgg, isTrue);
    expect(c.easterEggPulses, 1);
    type(c, '1');
    expect(c.easterEgg, isFalse);
    type(c, '42=');
    expect(c.easterEgg, isFalse);
  });

  test('large results use scientific notation', () {
    final c = newController();
    type(c, '11111111*11111111=');
    expect(c.resultText, '1.234568e14');
  });

  test('backspace after = clears, paste inserts numbers', () {
    final c = newController();
    type(c, '2+2=<');
    expect(c.expression, '');
    expect(c.pasteText('1,250'), isTrue);
    expect(c.expression, '1250');
    expect(c.pasteText('not a number'), isFalse);
  });
}
