import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/domain/entities/approval_entity.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';

class ApprovalsState {
  final List<ApprovalWithTransaction> pendingApprovals;
  final bool isLoading;
  final String? error;

  const ApprovalsState({
    this.pendingApprovals = const [],
    this.isLoading = true,
    this.error,
  });

  ApprovalsState copyWith({
    List<ApprovalWithTransaction>? pendingApprovals,
    bool? isLoading,
    String? error,
  }) {
    return ApprovalsState(
      pendingApprovals: pendingApprovals ?? this.pendingApprovals,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class ApprovalWithTransaction {
  final ApprovalEntity approval;
  final TransactionEntity transaction;

  const ApprovalWithTransaction({
    required this.approval,
    required this.transaction,
  });
}

class ApprovalsNotifier extends StateNotifier<ApprovalsState> {
  final Ref _ref;

  ApprovalsNotifier(this._ref) : super(const ApprovalsState()) {
    loadApprovals();
  }

  Future<void> loadApprovals() async {
    state = state.copyWith(isLoading: true);

    try {
      final userRepo = _ref.read(userRepositoryProvider);
      final approvalRepo = _ref.read(approvalRepositoryProvider);
      final txnRepo = _ref.read(transactionRepositoryProvider);

      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;
      if (user == null) {
        state = state.copyWith(isLoading: false);
        return;
      }

      final approvalsResult =
          await approvalRepo.getPendingApprovalsForUser(user.id);
      final approvals = approvalsResult.value ?? [];

      final withTransactions = <ApprovalWithTransaction>[];
      for (final approval in approvals) {
        final txnResult =
            await txnRepo.getTransactionById(approval.transactionId);
        final txn = txnResult.value;
        if (txn != null) {
          withTransactions.add(ApprovalWithTransaction(
            approval: approval,
            transaction: txn,
          ));
        }
      }

      state = state.copyWith(
        pendingApprovals: withTransactions,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> approveTransaction(ApprovalEntity approval) async {
    try {
      final approvalRepo = _ref.read(approvalRepositoryProvider);
      final txnRepo = _ref.read(transactionRepositoryProvider);
      final cryptoService = _ref.read(cryptoServiceProvider);
      final userRepo = _ref.read(userRepositoryProvider);
      final syncEngine = _ref.read(syncEngineProvider);

      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;
      if (user == null) return;

      final now = DateTime.now();
      final updatedApproval = approval.copyWith(
        status: ApprovalStatus.approved,
        updatedAt: now,
      );

      // Sign the approval
      final signature = await cryptoService.sign(
        updatedApproval.signingPayload,
        user.privateKey,
      );

      final signedApproval = updatedApproval.copyWith(signature: signature);
      await approvalRepo.updateApproval(signedApproval);

      // Check if all approvals for this transaction are approved
      final allApprovalsResult =
          await approvalRepo.getApprovalsByTransactionId(
              approval.transactionId);
      final allApprovals = allApprovalsResult.value ?? [];

      final allApproved = allApprovals
          .every((a) => a.status == ApprovalStatus.approved);

      if (allApproved) {
        final txnResult =
            await txnRepo.getTransactionById(approval.transactionId);
        final txn = txnResult.value;
        if (txn != null) {
          final updatedTxn =
              txn.copyWith(status: TransactionStatus.confirmed);
          await txnRepo.updateTransaction(updatedTxn);
        }
      }

      await syncEngine.propagateApproval(signedApproval);
      await loadApprovals();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> rejectTransaction(
      ApprovalEntity approval, String? comment) async {
    try {
      final approvalRepo = _ref.read(approvalRepositoryProvider);
      final txnRepo = _ref.read(transactionRepositoryProvider);
      final cryptoService = _ref.read(cryptoServiceProvider);
      final userRepo = _ref.read(userRepositoryProvider);
      final syncEngine = _ref.read(syncEngineProvider);

      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;
      if (user == null) return;

      final now = DateTime.now();
      final updatedApproval = approval.copyWith(
        status: ApprovalStatus.rejected,
        comment: comment,
        updatedAt: now,
      );

      final signature = await cryptoService.sign(
        updatedApproval.signingPayload,
        user.privateKey,
      );

      final signedApproval = updatedApproval.copyWith(signature: signature);
      await approvalRepo.updateApproval(signedApproval);

      // Reject the transaction
      final txnResult =
          await txnRepo.getTransactionById(approval.transactionId);
      final txn = txnResult.value;
      if (txn != null) {
        final updatedTxn = txn.copyWith(status: TransactionStatus.rejected);
        await txnRepo.updateTransaction(updatedTxn);
      }

      await syncEngine.propagateApproval(signedApproval);
      await loadApprovals();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> requestEdit(
      ApprovalEntity approval, String comment) async {
    try {
      final approvalRepo = _ref.read(approvalRepositoryProvider);
      final cryptoService = _ref.read(cryptoServiceProvider);
      final userRepo = _ref.read(userRepositoryProvider);
      final syncEngine = _ref.read(syncEngineProvider);

      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;
      if (user == null) return;

      final now = DateTime.now();
      final updatedApproval = approval.copyWith(
        status: ApprovalStatus.editRequested,
        comment: comment,
        updatedAt: now,
      );

      final signature = await cryptoService.sign(
        updatedApproval.signingPayload,
        user.privateKey,
      );

      final signedApproval = updatedApproval.copyWith(signature: signature);
      await approvalRepo.updateApproval(signedApproval);
      await syncEngine.propagateApproval(signedApproval);
      await loadApprovals();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final approvalsProvider =
    StateNotifierProvider<ApprovalsNotifier, ApprovalsState>((ref) {
  return ApprovalsNotifier(ref);
});
