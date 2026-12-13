import 'package:alannah/logic/number_formatter.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

const m = NumberFormatter.minus;

void main() {
  final f = NumberFormatter('en_US');
  Decimal d(String s) => Decimal.parse(s);

  test('groups thousands and strips trailing zeros', () {
    expect(f.formatResult(d('1234567.500')), '1,234,567.5');
    expect(f.formatResult(d('1000')), '1,000');
    expect(f.formatResult(d('0.3')), '0.3');
  });

  test('negative zero is never shown', () {
    expect(f.formatResult(d('-0')), '0');
    expect(f.formatResult(d('-0.000')), '0');
    expect(f.formatResult(d('-2.5')), '${m}2.5');
  });

  test('12 significant digits on screen', () {
    expect(f.formatResult(d('0.333333333333333333')), '0.333333333333');
    expect(f.formatResult(d('123456789012')), '123,456,789,012');
  });

  test('large numbers switch to scientific notation', () {
    expect(f.formatResult(d('1234567890123456')), '1.234568e15');
    expect(f.formatResult(d('1000000000000')), '1e12');
    expect(f.formatResult(d('-1234567890123456')), '${m}1.234568e15');
    expect(f.formatResult(d('0.0000000001234567891')), '1.234568e${m}10');
  });

  test('formats typed literals as typed', () {
    expect(f.formatLiteral('1234.50'), '1,234.50');
    expect(f.formatLiteral('7.'), '7.');
    expect(f.formatLiteral('0.07'), '0.07');
  });

  test('formats expressions with true symbols', () {
    expect(f.formatExpression('12*3-4/2+1'), '12 \u00D7 3 $m 4 \u00F7 2 + 1');
    expect(f.formatExpression('(-5)*-2'), '(${m}5) \u00D7 ${m}2');
    expect(f.formatExpression('1000+10%'), '1,000 + 10%');
  });

  test('uses locale separators', () {
    final de = NumberFormatter('de_DE');
    expect(de.formatResult(d('1234.5')), '1.234,5');
    expect(de.decimalSeparator, ',');
  });

  test('parses clipboard numbers', () {
    expect(f.parseUserNumber(' 1,234.5 '), d('1234.5'));
    expect(f.parseUserNumber('-12'), d('-12'));
    expect(f.parseUserNumber('${m}3'), d('-3'));
    expect(f.parseUserNumber('hello'), isNull);
    expect(f.parseUserNumber('1e200'), isNull);
  });
}
