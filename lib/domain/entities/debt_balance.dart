import 'package:equatable/equatable.dart';

class DebtBalance extends Equatable {
  final String fromUserId;
  final String toUserId;
  final double amount;
  final String currency;

  const DebtBalance({
    required this.fromUserId,
    required this.toUserId,
    required this.amount,
    required this.currency,
  });

  @override
  List<Object?> get props => [fromUserId, toUserId, amount, currency];
}
