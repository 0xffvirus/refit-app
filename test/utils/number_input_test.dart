import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/utils/number_input.dart';

void main() {
  test('reads the digits and separators people type', () {
    const cases = {
      '81.5': 81.5,
      ' 81,5 ': 81.5,
      '٨١٫٥': 81.5,
      '٨١،٥': 81.5,
      '۸۱٫۵': 81.5,
      '1,500': 1500.0,
      '١٬٥٠٠': 1500.0,
      '1,500.5': 1500.5,
      '80.': 80.0,
      '.5': 0.5,
      '0': 0.0,
    };
    cases.forEach(
      (text, value) => expect(parseNumber(text), value, reason: text),
    );
  });

  test('rejects everything else', () {
    for (final text in [
      '',
      'abc',
      '-5',
      '1e5',
      'NaN',
      '1.2.3',
      '1,5,0',
      '.',
      '9' * 400,
    ]) {
      expect(parseNumber(text), isNull, reason: text);
    }
  });

  test('whole numbers must be whole', () {
    expect(parseWholeNumber('١٠٬٠٠٠'), 10000);
    expect(parseWholeNumber('2.5'), isNull);
  });

  test('keeps the sign in front in Arabic text', () {
    expect(signed(200), '\u2066+200\u2069');
    expect(signed(-1.5, decimals: 1), '\u2066-1.5\u2069');
    expect(signed(0), '\u20660\u2069');
  });
}
