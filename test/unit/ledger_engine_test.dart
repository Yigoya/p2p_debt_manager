import 'package:flutter_test/flutter_test.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';
import 'package:p2p_debt_manager/ledger/ledger_engine.dart';

void main() {
  late LedgerEngine ledgerEngine;

  setUp(() {
    ledgerEngine = LedgerEngine();
  });

  group('LedgerEngine', () {
    group('calculateBalances', () {
      test('returns empty list when no transactions', () {
        final balances = ledgerEngine.calculateBalances([], 'user1');
        expect(balances, isEmpty);
      });

      test('calculates equal split correctly', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Lunch',
            amount: 300,
            currency: 'ETB',
            payerId: 'user1',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.equal,
            splitValues: {'user1': 150, 'user2': 150},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig1',
          ),
        ];

        final balances =
            ledgerEngine.calculateBalances(transactions, 'user1');
        expect(balances.length, 1);
        expect(balances[0].fromUserId, 'user2');
        expect(balances[0].toUserId, 'user1');
        expect(balances[0].amount, 150);
      });

      test('calculates balance when current user owes', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Dinner',
            amount: 400,
            currency: 'ETB',
            payerId: 'user2',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.equal,
            splitValues: {'user1': 200, 'user2': 200},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig1',
          ),
        ];

        final balances =
            ledgerEngine.calculateBalances(transactions, 'user1');
        expect(balances.length, 1);
        expect(balances[0].fromUserId, 'user1');
        expect(balances[0].toUserId, 'user2');
        expect(balances[0].amount, 200);
      });

      test('nets out mutual debts', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Lunch',
            amount: 300,
            currency: 'ETB',
            payerId: 'user1',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.equal,
            splitValues: {'user1': 150, 'user2': 150},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig1',
          ),
          TransactionEntity(
            id: 'txn2',
            title: 'Coffee',
            amount: 100,
            currency: 'ETB',
            payerId: 'user2',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.equal,
            splitValues: {'user1': 50, 'user2': 50},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig2',
          ),
        ];

        final balances =
            ledgerEngine.calculateBalances(transactions, 'user1');
        expect(balances.length, 1);
        // user2 owes user1: 150 - 50 = 100
        expect(balances[0].fromUserId, 'user2');
        expect(balances[0].toUserId, 'user1');
        expect(balances[0].amount, 100);
      });

      test('ignores pending transactions', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Lunch',
            amount: 300,
            currency: 'ETB',
            payerId: 'user1',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.equal,
            splitValues: {'user1': 150, 'user2': 150},
            createdAt: DateTime.now(),
            status: TransactionStatus.pending,
            signature: 'sig1',
          ),
        ];

        final balances =
            ledgerEngine.calculateBalances(transactions, 'user1');
        expect(balances, isEmpty);
      });

      test('handles multiple friends', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Dinner',
            amount: 600,
            currency: 'ETB',
            payerId: 'user1',
            participantIds: ['user1', 'user2', 'user3'],
            splitType: SplitType.equal,
            splitValues: {'user1': 200, 'user2': 200, 'user3': 200},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig1',
          ),
        ];

        final balances =
            ledgerEngine.calculateBalances(transactions, 'user1');
        expect(balances.length, 2);

        final user2Balance =
            balances.firstWhere((b) => b.fromUserId == 'user2');
        final user3Balance =
            balances.firstWhere((b) => b.fromUserId == 'user3');

        expect(user2Balance.amount, 200);
        expect(user3Balance.amount, 200);
      });

      test('handles custom split values', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Groceries',
            amount: 500,
            currency: 'ETB',
            payerId: 'user1',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.custom,
            splitValues: {'user1': 200, 'user2': 300},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig1',
          ),
        ];

        final balances =
            ledgerEngine.calculateBalances(transactions, 'user1');
        expect(balances.length, 1);
        expect(balances[0].fromUserId, 'user2');
        expect(balances[0].amount, 300);
      });
    });

    group('calculateTotalOwedToMe', () {
      test('sums all debts owed to current user', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Lunch',
            amount: 300,
            currency: 'ETB',
            payerId: 'user1',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.equal,
            splitValues: {'user1': 150, 'user2': 150},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig1',
          ),
          TransactionEntity(
            id: 'txn2',
            title: 'Dinner',
            amount: 400,
            currency: 'ETB',
            payerId: 'user1',
            participantIds: ['user1', 'user3'],
            splitType: SplitType.equal,
            splitValues: {'user1': 200, 'user3': 200},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig2',
          ),
        ];

        final total =
            ledgerEngine.calculateTotalOwedToMe(transactions, 'user1');
        expect(total, 350);
      });
    });

    group('calculateTotalIOwe', () {
      test('sums all debts current user owes', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Lunch',
            amount: 300,
            currency: 'ETB',
            payerId: 'user2',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.equal,
            splitValues: {'user1': 150, 'user2': 150},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig1',
          ),
        ];

        final total =
            ledgerEngine.calculateTotalIOwe(transactions, 'user1');
        expect(total, 150);
      });
    });

    group('calculateBalanceBetween', () {
      test('returns positive when friend owes user', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Lunch',
            amount: 300,
            currency: 'ETB',
            payerId: 'user1',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.equal,
            splitValues: {'user1': 150, 'user2': 150},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig1',
          ),
        ];

        final balance = ledgerEngine.calculateBalanceBetween(
            transactions, 'user1', 'user2');
        expect(balance, 150);
      });

      test('returns negative when user owes friend', () {
        final transactions = [
          TransactionEntity(
            id: 'txn1',
            title: 'Lunch',
            amount: 300,
            currency: 'ETB',
            payerId: 'user2',
            participantIds: ['user1', 'user2'],
            splitType: SplitType.equal,
            splitValues: {'user1': 150, 'user2': 150},
            createdAt: DateTime.now(),
            status: TransactionStatus.confirmed,
            signature: 'sig1',
          ),
        ];

        final balance = ledgerEngine.calculateBalanceBetween(
            transactions, 'user1', 'user2');
        expect(balance, -150);
      });

      test('returns zero when settled', () {
        final balance =
            ledgerEngine.calculateBalanceBetween([], 'user1', 'user2');
        expect(balance, 0);
      });
    });

    group('calculateSplitValues', () {
      test('equal split divides evenly', () {
        final result = LedgerEngine.calculateSplitValues(
          amount: 300,
          participantIds: ['user1', 'user2', 'user3'],
          splitType: SplitType.equal,
        );

        expect(result['user1'], 100);
        expect(result['user2'], 100);
        expect(result['user3'], 100);
      });

      test('percentage split calculates correctly', () {
        final result = LedgerEngine.calculateSplitValues(
          amount: 1000,
          participantIds: ['user1', 'user2'],
          splitType: SplitType.percentage,
          customValues: {'user1': 60, 'user2': 40},
        );

        expect(result['user1'], 600);
        expect(result['user2'], 400);
      });

      test('custom split passes through values', () {
        final customValues = {'user1': 200.0, 'user2': 300.0};
        final result = LedgerEngine.calculateSplitValues(
          amount: 500,
          participantIds: ['user1', 'user2'],
          splitType: SplitType.custom,
          customValues: customValues,
        );

        expect(result, customValues);
      });
    });
  });
}
