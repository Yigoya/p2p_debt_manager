import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';
import 'package:p2p_debt_manager/domain/entities/user_entity.dart';
import 'package:p2p_debt_manager/domain/entities/debt_balance.dart';

class DashboardState {
  final UserEntity? currentUser;
  final List<TransactionEntity> recentTransactions;
  final List<DebtBalance> balances;
  final double totalOwedToMe;
  final double totalIOwe;
  final bool isLoading;
  final String? error;

  const DashboardState({
    this.currentUser,
    this.recentTransactions = const [],
    this.balances = const [],
    this.totalOwedToMe = 0,
    this.totalIOwe = 0,
    this.isLoading = true,
    this.error,
  });

  DashboardState copyWith({
    UserEntity? currentUser,
    List<TransactionEntity>? recentTransactions,
    List<DebtBalance>? balances,
    double? totalOwedToMe,
    double? totalIOwe,
    bool? isLoading,
    String? error,
  }) {
    return DashboardState(
      currentUser: currentUser ?? this.currentUser,
      recentTransactions: recentTransactions ?? this.recentTransactions,
      balances: balances ?? this.balances,
      totalOwedToMe: totalOwedToMe ?? this.totalOwedToMe,
      totalIOwe: totalIOwe ?? this.totalIOwe,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  final Ref _ref;

  DashboardNotifier(this._ref) : super(const DashboardState()) {
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true);

    try {
      final userRepo = _ref.read(userRepositoryProvider);
      final txnRepo = _ref.read(transactionRepositoryProvider);
      final ledger = _ref.read(ledgerEngineProvider);

      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;

      if (user == null) {
        state = state.copyWith(isLoading: false);
        return;
      }

      final txnResult = await txnRepo.getAllTransactions();
      final transactions = txnResult.value ?? [];

      final balances = ledger.calculateBalances(transactions, user.id);
      final owedToMe = ledger.calculateTotalOwedToMe(transactions, user.id);
      final iOwe = ledger.calculateTotalIOwe(transactions, user.id);

      // Sort by date, most recent first
      final sorted = List<TransactionEntity>.from(transactions)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      state = state.copyWith(
        currentUser: user,
        recentTransactions: sorted.take(10).toList(),
        balances: balances,
        totalOwedToMe: owedToMe,
        totalIOwe: iOwe,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
}

final dashboardProvider =
    StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  return DashboardNotifier(ref);
});
