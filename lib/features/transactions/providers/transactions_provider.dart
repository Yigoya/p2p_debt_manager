import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/core/utils/id_generator.dart';
import 'package:p2p_debt_manager/domain/entities/approval_entity.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';

class TransactionsState {
  final List<TransactionEntity> transactions;
  final String? currentUserId;
  final bool isLoading;
  final String? error;
  final TransactionFilter filter;

  const TransactionsState({
    this.transactions = const [],
    this.currentUserId,
    this.isLoading = true,
    this.error,
    this.filter = TransactionFilter.all,
  });

  TransactionsState copyWith({
    List<TransactionEntity>? transactions,
    String? currentUserId,
    bool? isLoading,
    String? error,
    TransactionFilter? filter,
  }) {
    return TransactionsState(
      transactions: transactions ?? this.transactions,
      currentUserId: currentUserId ?? this.currentUserId,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      filter: filter ?? this.filter,
    );
  }
}

enum TransactionFilter {
  all,
  pending,
  confirmed,
  paymentRequested,
  paid,
  rejected,
}

class TransactionsNotifier extends StateNotifier<TransactionsState> {
  final Ref _ref;

  TransactionsNotifier(this._ref) : super(const TransactionsState()) {
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    state = state.copyWith(isLoading: true);

    try {
      final userRepo = _ref.read(userRepositoryProvider);
      final txnRepo = _ref.read(transactionRepositoryProvider);
      final userResult = await userRepo.getCurrentUser();
      final currentUserId = userResult.value?.id;
      final result = await txnRepo.getAllTransactions();
      var transactions = result.value ?? [];

      // Apply filter
      switch (state.filter) {
        case TransactionFilter.pending:
          transactions = transactions
              .where((t) => t.status == TransactionStatus.pending)
              .toList();
          break;
        case TransactionFilter.confirmed:
          transactions = transactions
              .where((t) => t.status == TransactionStatus.confirmed)
              .toList();
          break;
        case TransactionFilter.paymentRequested:
          transactions = transactions
              .where((t) => t.status == TransactionStatus.paymentRequested)
              .toList();
          break;
        case TransactionFilter.rejected:
          transactions = transactions
              .where((t) => t.status == TransactionStatus.rejected)
              .toList();
          break;
        case TransactionFilter.paid:
          transactions = transactions
              .where((t) => t.status == TransactionStatus.paid)
              .toList();
          break;
        case TransactionFilter.all:
          break;
      }

      // Sort by date
      transactions.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      state = state.copyWith(transactions: transactions, isLoading: false);
      state = state.copyWith(currentUserId: currentUserId);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setFilter(TransactionFilter filter) {
    state = state.copyWith(filter: filter);
    loadTransactions();
  }

  Future<void> createTransaction({
    required String title,
    String? description,
    required double amount,
    required String currency,
    required List<String> participantIds,
    required SplitType splitType,
    Map<String, double>? customSplitValues,
  }) async {
    try {
      final userRepo = _ref.read(userRepositoryProvider);
      final txnRepo = _ref.read(transactionRepositoryProvider);
      final approvalRepo = _ref.read(approvalRepositoryProvider);
      final cryptoService = _ref.read(cryptoServiceProvider);
      final syncEngine = _ref.read(syncEngineProvider);

      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;
      if (user == null) {
        state = state.copyWith(error: 'User not found');
        return;
      }

      // All participants include the payer
      final allParticipants = <String>{user.id, ...participantIds}.toList();

      // Calculate split values
      final splitValues = _calculateSplitValues(
        amount: amount,
        participantIds: allParticipants,
        splitType: splitType,
        customValues: customSplitValues,
      );

      final txnId = IdGenerator.generate();
      final now = DateTime.now();

      // Create unsigned transaction first to get signing payload
      var transaction = TransactionEntity(
        id: txnId,
        title: title,
        description: description,
        amount: amount,
        currency: currency,
        payerId: user.id,
        participantIds: allParticipants,
        splitType: splitType,
        splitValues: splitValues,
        createdAt: now,
        status: TransactionStatus.pending,
        signature: '',
      );

      // Sign the transaction
      final signature = await cryptoService.sign(
        transaction.signingPayload,
        user.privateKey,
      );

      transaction = transaction.copyWith(signature: signature);

      // Save to database
      await txnRepo.createTransaction(transaction);

      // Create approval records for non-payer participants
      for (final participantId in participantIds) {
        if (participantId == user.id) continue;

        final approval = ApprovalEntity(
          id: IdGenerator.generate(),
          transactionId: txnId,
          participantId: participantId,
          status: ApprovalStatus.pending,
          createdAt: now,
          updatedAt: now,
          signature: '',
        );
        await approvalRepo.createApproval(approval);
      }

      // Propagate to peers
      await syncEngine.propagateTransaction(transaction);

      await loadTransactions();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> requestPaidConfirmation(TransactionEntity transaction) async {
    try {
      if (transaction.status != TransactionStatus.confirmed) {
        return;
      }

      final userRepo = _ref.read(userRepositoryProvider);
      final approvalRepo = _ref.read(approvalRepositoryProvider);
      final cryptoService = _ref.read(cryptoServiceProvider);
      final txnRepo = _ref.read(transactionRepositoryProvider);
      final syncEngine = _ref.read(syncEngineProvider);

      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;
      if (user == null) return;

      // Only a debtor participant can request paid confirmation from payer.
      if (user.id == transaction.payerId ||
          !transaction.participantIds.contains(user.id)) {
        return;
      }

      final now = DateTime.now();
      final paidApproval = ApprovalEntity(
        id: '${transaction.id}_paid_${transaction.payerId}_${user.id}',
        transactionId: transaction.id,
        participantId: transaction.payerId,
        status: ApprovalStatus.pending,
        comment: 'paid_request:${user.id}',
        createdAt: now,
        updatedAt: now,
        signature: '',
      );

      final signature = await cryptoService.sign(
        paidApproval.signingPayload,
        user.privateKey,
      );
      final signedPaidApproval = paidApproval.copyWith(signature: signature);

      await approvalRepo.createApproval(signedPaidApproval);

      final paymentRequestedTxn = transaction.copyWith(
        status: TransactionStatus.paymentRequested,
        version: transaction.version + 1,
      );

      await txnRepo.updateTransaction(paymentRequestedTxn);
      await syncEngine.propagateApproval(signedPaidApproval);
      await syncEngine.propagateTransaction(paymentRequestedTxn);
      await loadTransactions();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Map<String, double> _calculateSplitValues({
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
        return customValues ?? {};

      case SplitType.percentage:
        if (customValues == null) return {};
        return {
          for (final entry in customValues.entries)
            entry.key: amount * entry.value / 100.0,
        };
    }
  }
}

final transactionsProvider =
    StateNotifierProvider<TransactionsNotifier, TransactionsState>((ref) {
      return TransactionsNotifier(ref);
    });
