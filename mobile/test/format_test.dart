import 'package:bhandaarx/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatRs', () {
    test('uses Nepali digit grouping', () {
      expect(formatRs(0), 'Rs. 0');
      expect(formatRs(999), 'Rs. 999');
      expect(formatRs(1250), 'Rs. 1,250');
      expect(formatRs(100000), 'Rs. 1,00,000');
      expect(formatRs(1234567), 'Rs. 12,34,567');
    });
    test('shows paisa only when needed', () {
      expect(formatRs(99.5), 'Rs. 99.50');
      expect(formatRs(1250.05), 'Rs. 1,250.05');
    });
    test('handles a loss', () {
      expect(formatRs(-422), 'Rs. -422');
    });
  });

  group('parsePaisa', () {
    test('accepts whole and two-decimal amounts', () {
      expect(parsePaisa('12'), 1200);
      expect(parsePaisa(' 1250.50 '), 125050);
      expect(parsePaisa('0.5'), 50);
    });
    test('rejects everything else', () {
      expect(parsePaisa(''), isNull);
      expect(parsePaisa('1,200'), isNull);
      expect(parsePaisa('12.345'), isNull);
      expect(parsePaisa('-5'), isNull);
      expect(parsePaisa('abc'), isNull);
    });
  });

  group('parseWhole', () {
    test('accepts digits only', () {
      expect(parseWhole('12'), 12);
      expect(parseWhole('1.5'), isNull);
      expect(parseWhole(''), isNull);
    });
  });

  group('formatShort', () {
    test('shortens chart labels', () {
      expect(formatShort(0), '0');
      expect(formatShort(850), '850');
      expect(formatShort(1000), '1k');
      expect(formatShort(1480), '1.5k');
      expect(formatShort(4105), '4.1k');
      expect(formatShort(12000), '12k');
      expect(formatShort(150000), '1.5L');
    });
  });
}
