import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/utils/currency_input_formatter.dart';

void main() {
  group('CurrencyInputFormatter', () {
    final formatter = CurrencyInputFormatter();

    TextEditingValue format(String text) {
      return formatter.formatEditUpdate(
        const TextEditingValue(),
        TextEditingValue(text: text),
      );
    }

    test('formats empty input as empty', () {
      expect(format('').text, '');
    });

    test('formats single digit as cents', () {
      expect(format('5').text, '0.05');
    });

    test('formats two digits as cents', () {
      expect(format('50').text, '0.50');
    });

    test('formats three digits with dollar separator', () {
      expect(format('500').text, '5.00');
    });

    test('formats four digits with dollar separator', () {
      expect(format('1250').text, '12.50');
    });

    test('adds thousands separator', () {
      expect(format('123456').text, '1,234.56');
    });

    test('strips non-digit characters', () {
      expect(format('abc123def').text, '1.23');
    });

    test('handles leading zeros', () {
      expect(format('00123').text, '1.23');
    });

    test('positions cursor at end', () {
      final result = format('1250');
      expect(result.selection.baseOffset, 5);
      expect(result.selection.extentOffset, 5);
    });

    test('returns empty for all non-digits', () {
      expect(format('abc').text, '');
    });

    test('handles large amounts', () {
      expect(format('1234567890').text, '12,345,678.90');
    });

    test('preserves only digits from mixed input', () {
      expect(format('1,2.3-4').text, '12.34');
    });
  });
}
