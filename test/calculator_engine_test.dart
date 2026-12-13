import 'package:alannah/logic/calculator_engine.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

const engine = CalculatorEngine();

Decimal? value(String expression) {
  final result = engine.evaluate(expression);
  return result is CalcSuccess ? result.value : null;
}

CalcError? failure(String expression) {
  final result = engine.evaluate(expression);
  return result is CalcFailure ? result.error : null;
}

Decimal d(String s) => Decimal.parse(s);

void main() {
  group('exact decimal arithmetic', () {
    test('0.1 + 0.2 = 0.3', () => expect(value('0.1+0.2'), d('0.3')));
    test('1 ÷ 3 × 3 = 1', () => expect(value('1/3*3'), d('1')));
    test('2 ÷ 3 × 3 = 2', () => expect(value('2/3*3'), d('2')));
    test('10 ÷ 4 = 2.5', () => expect(value('10/4'), d('2.5')));
    test('large integers stay exact', () {
      expect(value('123456789012345*1000000'), d('123456789012345000000'));
    });
    test('display symbols are accepted', () {
      expect(value('6\u00F72\u00D73\u22121'), d('8'));
    });
  });

  group('precedence and parentheses', () {
    test('2 + 3 × 4 = 14', () => expect(value('2+3*4'), d('14')));
    test('(2 + 3) × 4 = 20', () => expect(value('(2+3)*4'), d('20')));
    test('left associative', () {
      expect(value('10-4-3'), d('3'));
      expect(value('100/10/5'), d('2'));
    });
    test('unary minus', () {
      expect(value('-5+2'), d('-3'));
      expect(value('2*-3'), d('-6'));
      expect(value('(-5)*(-2)'), d('10'));
      expect(value('-3\u00B2'), d('-9'));
    });
    test('square root, square and pi', () {
      expect(value('\u221A16'), d('4'));
      expect(value('\u221A2*\u221A2'), d('2'));
      expect(value('3\u00B2+4\u00B2'), d('25'));
      expect(value('2*\u03C0').toString().startsWith('6.283185307179586'), isTrue);
    });
  });

  group('percent', () {
    test('50% = 0.5', () => expect(value('50%'), d('0.5')));
    test('200 + 10% = 220', () => expect(value('200+10%'), d('220')));
    test('200 − 10% = 180', () => expect(value('200-10%'), d('180')));
    test('200 × 10% = 20', () => expect(value('200*10%'), d('20')));
    test('200 ÷ 10% = 2000', () => expect(value('200/10%'), d('2000')));
  });

  group('errors', () {
    test('divide by zero', () {
      expect(failure('5/0'), CalcError.divideByZero);
      expect(CalcError.divideByZero.message, 'Cannot divide by 0');
    });
    test('overflow beyond 1e100', () {
      expect(failure('10000000000\u00B2\u00B2\u00B2\u00B2'), CalcError.overflow);
      expect(CalcError.overflow.message, 'Number too large');
    });
    test('malformed expressions', () {
      for (final bad in ['5+', '*5', '(', '()', '5)', '1..2', '', '\u221A-4']) {
        expect(failure(bad), CalcError.invalid, reason: bad);
      }
    });
  });

  group('literals', () {
    test('answer literal keeps working precision', () {
      final third = engine.evaluate('1/3') as CalcSuccess;
      expect(value('${third.literal}*3'), d('1'));
    });
    test('scientific answer literal', () {
      final big = value('9999999999999999999999\u00B2')!;
      final literal = CalculatorEngine.toAnswerLiteral(big);
      expect(literal.contains('e'), isTrue);
      expect(value(literal), big);
    });
    test('zero is never negative', () {
      expect(value('-0').toString(), '0');
      expect(value('5-5').toString(), '0');
    });
  });
}
