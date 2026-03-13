import 'package:flutter_test/flutter_test.dart';
import 'package:p2p_debt_manager/ai/nlp_expense_parser.dart';

void main() {
  late NlpExpenseParser parser;

  setUp(() {
    parser = NlpExpenseParser();
  });

  group('NlpExpenseParser', () {
    test('parses amount from simple input', () {
      final result = parser.parse('I paid 600 birr for dinner');
      expect(result.amount, 600);
    });

    test('parses amount without currency suffix', () {
      final result = parser.parse('paid 300 for lunch');
      expect(result.amount, 300);
    });

    test('detects payer as current user', () {
      final result = parser.parse('I paid 500 for groceries');
      expect(result.payerName, 'me');
    });

    test('extracts participant names', () {
      final result = parser.parse('I paid 600 birr dinner for me and Abel');
      expect(result.participantNames, contains('Abel'));
    });

    test('extracts multiple participants', () {
      final result =
          parser.parse('Spent 900 on dinner for me and Abel and Nahom');
      expect(result.participantNames, containsAll(['Abel', 'Nahom']));
    });

    test('identifies common expense types', () {
      final result = parser.parse('I paid 150 for coffee with Abel');
      expect(result.title?.toLowerCase(), contains('coffee'));
    });

    test('detects ETB as default currency', () {
      final result = parser.parse('I paid 300 birr for lunch');
      expect(result.currency, 'ETB');
    });

    test('detects USD currency', () {
      final result = parser.parse('I paid 50 dollar for taxi');
      expect(result.currency, 'USD');
    });

    test('returns invalid for empty input', () {
      final result = parser.parse('');
      expect(result.isValid, isFalse);
    });

    test('returns invalid for text without amount', () {
      final result = parser.parse('went to lunch with Abel');
      expect(result.isValid, isFalse);
    });

    test('parses decimal amounts', () {
      final result = parser.parse('I paid 99.50 for coffee');
      expect(result.amount, 99.50);
    });

    test('extracts names after "with"', () {
      final result = parser.parse('Spent 200 on lunch with Abel');
      expect(result.participantNames, contains('Abel'));
    });
  });
}
