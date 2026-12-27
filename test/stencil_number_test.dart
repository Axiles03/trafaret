import 'package:flutter_test/flutter_test.dart';
import 'package:trafaret/models/stencil_number.dart';

void main() {
  test('valid numbers', () {
    for (final s in ['8', '0', '15', '105', '9999', '07']) {
      expect(StencilNumber.isValid(s), isTrue, reason: s);
    }
  });

  test('invalid numbers', () {
    for (final s in [
      null,
      '',
      '12345',
      'a',
      '1a',
      '-1',
      '1.5',
      ' 8',
      '16:20',
    ]) {
      expect(StencilNumber.isValid(s), isFalse, reason: '$s');
    }
  });

  test('partial input', () {
    expect(StencilNumber.isAcceptableInput(''), isTrue);
    expect(StencilNumber.isAcceptableInput('123'), isTrue);
    expect(StencilNumber.isAcceptableInput('12345'), isFalse);
    expect(StencilNumber.isAcceptableInput('x'), isFalse);
  });

  test('sanitize keeps digits and falls back to default', () {
    expect(StencilNumber.sanitize('8'), '8');
    expect(StencilNumber.sanitize(' 1a2 '), '12');
    expect(StencilNumber.sanitize('123456'), '1234');
    expect(StencilNumber.sanitize(''), StencilNumber.defaultValue);
    expect(StencilNumber.sanitize(null), StencilNumber.defaultValue);
  });

  test('step increments and clamps', () {
    expect(StencilNumber.step('8', 1), '9');
    expect(StencilNumber.step('9', 1), '10');
    expect(StencilNumber.step('0', -1), '0');
    expect(StencilNumber.step('9999', 1), '9999');
    expect(StencilNumber.step('07', 1), '8');
  });
}
