import 'package:p2p_debt_manager/domain/entities/debt_balance.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';

class LedgerEngine {
  /// Calculate all debt balances from confirmed transactions.
  /// Balances are always derived from transactions, never stored.
  List<DebtBalance> calculateBalances(
    List<TransactionEntity> transactions,
    String currentUserId,
  ) {
    // net[userId] = net amount that userId owes to currentUser
    // positive = they owe currentUser, negative = currentUser owes them
    final Map<String, double> netBalances = {};

    for (final txn in transactions) {
      if (txn.status != TransactionStatus.confirmed &&
          txn.status != TransactionStatus.paymentRequested) {
        continue;
      }

      final payerId = txn.payerId;

      for (final participantId in txn.participantIds) {
        if (participantId == payerId) continue;

        final share = txn.splitValues[participantId] ?? 0.0;
        if (share <= 0) continue;

        if (payerId == currentUserId) {
          // Current user paid, participant owes currentUser
          netBalances[participantId] =
              (netBalances[participantId] ?? 0.0) + share;
        } else if (participantId == currentUserId) {
          // Someone else paid, currentUser owes them
          netBalances[payerId] = (netBalances[payerId] ?? 0.0) - share;
        }
      }
    }

    final balances = <DebtBalance>[];
    for (final entry in netBalances.entries) {
      final userId = entry.key;
      final amount = entry.value;

      if (amount.abs() < 0.01) continue;

      if (amount > 0) {
        // userId owes currentUser
        balances.add(
          DebtBalance(
            fromUserId: userId,
            toUserId: currentUserId,
            amount: amount,
            currency: 'ETB',
          ),
        );
      } else {
        // currentUser owes userId
        balances.add(
          DebtBalance(
            fromUserId: currentUserId,
            toUserId: userId,
            amount: -amount,
            currency: 'ETB',
          ),
        );
      }
    }

    return balances;
  }

  /// Calculate total owed to the current user
  double calculateTotalOwedToMe(
    List<TransactionEntity> transactions,
    String currentUserId,
  ) {
    final balances = calculateBalances(transactions, currentUserId);
    double total = 0;
    for (final balance in balances) {
      if (balance.toUserId == currentUserId) {
        total += balance.amount;
      }
    }
    return total;
  }

  /// Calculate total the current user owes others
  double calculateTotalIOwe(
    List<TransactionEntity> transactions,
    String currentUserId,
  ) {
    final balances = calculateBalances(transactions, currentUserId);
    double total = 0;
    for (final balance in balances) {
      if (balance.fromUserId == currentUserId) {
        total += balance.amount;
      }
    }
    return total;
  }

  /// Calculate balance between two specific users
  double calculateBalanceBetween(
    List<TransactionEntity> transactions,
    String userId1,
    String userId2,
  ) {
    final balances = calculateBalances(transactions, userId1);
    for (final balance in balances) {
      if (balance.fromUserId == userId2 && balance.toUserId == userId1) {
        return balance.amount; // userId2 owes userId1
      }
      if (balance.fromUserId == userId1 && balance.toUserId == userId2) {
        return -balance.amount; // userId1 owes userId2
      }
    }
    return 0.0;
  }

  /// Calculate split values based on split type
  static Map<String, double> calculateSplitValues({
    required double amount,
    required List<String> participantIds,
    required SplitType splitType,
    Map<String, double>? customValues,
  }) {
    switch (splitType) {
      case SplitType.equal:
        final share = amount / participantIds.length;
        return {for (final id in participantIds) id: share};

      case SplitType.custom:
        if (customValues == null) {
          throw ArgumentError('Custom values required for custom split');
        }
        return customValues;

      case SplitType.percentage:
        if (customValues == null) {
          throw ArgumentError(
            'Percentage values required for percentage split',
          );
        }
        return {
          for (final entry in customValues.entries)
            entry.key: amount * entry.value / 100.0,
        };
    }
  }
}
