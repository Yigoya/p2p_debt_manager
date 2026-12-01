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
  static const String _paidRequestPrefix = 'paid_request:';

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

      final approvalsResult = await approvalRepo.getPendingApprovalsForUser(
        user.id,
      );
      final approvals = approvalsResult.value ?? [];

      final withTransactions = <ApprovalWithTransaction>[];
      for (final approval in approvals) {
        final txnResult = await txnRepo.getTransactionById(
          approval.transactionId,
        );
        final txn = txnResult.value;
        if (txn != null) {
          withTransactions.add(
            ApprovalWithTransaction(approval: approval, transaction: txn),
          );
        }
      }

      state = state.copyWith(
        pendingApprovals: withTransactions,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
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

      final isPaidRequest =
          signedApproval.comment?.startsWith(_paidRequestPrefix) ?? false;

      final txnResult = await txnRepo.getTransactionById(
        approval.transactionId,
      );
      final txn = txnResult.value;
      if (txn == null) {
        await syncEngine.propagateApproval(signedApproval);
        await loadApprovals();
        return;
      }

      if (isPaidRequest) {
        final updatedTxn = txn.copyWith(
          status: TransactionStatus.paid,
          version: txn.version + 1,
        );
        await txnRepo.updateTransaction(updatedTxn);
        await syncEngine.propagateTransaction(updatedTxn);
      } else {
        // Check if all debt approvals for this transaction are approved
        final allApprovalsResult = await approvalRepo
            .getApprovalsByTransactionId(approval.transactionId);
        final allApprovals = allApprovalsResult.value ?? [];
        final debtApprovals = allApprovals
            .where((a) => !(a.comment?.startsWith(_paidRequestPrefix) ?? false))
            .toList();

        final allApproved =
            debtApprovals.isNotEmpty &&
            debtApprovals.every((a) => a.status == ApprovalStatus.approved);

        if (allApproved) {
          final updatedTxn = txn.copyWith(
            status: TransactionStatus.confirmed,
            version: txn.version + 1,
          );
          await txnRepo.updateTransaction(updatedTxn);
          await syncEngine.propagateTransaction(updatedTxn);
        }
      }

      await syncEngine.propagateApproval(signedApproval);
      await loadApprovals();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> approveByTransactionId(String transactionId) async {
    try {
      final userRepo = _ref.read(userRepositoryProvider);
      final approvalRepo = _ref.read(approvalRepositoryProvider);

      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;
      if (user == null) return;

      final approvalsResult = await approvalRepo.getPendingApprovalsForUser(
        user.id,
      );
      final pending = approvalsResult.value ?? [];

      ApprovalEntity? approval;
      for (final a in pending) {
        if (a.transactionId == transactionId) {
          approval = a;
          break;
        }
      }
      if (approval == null) return;

      await approveTransaction(approval);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> rejectTransaction(
    ApprovalEntity approval,
    String? comment,
  ) async {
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

      final txnResult = await txnRepo.getTransactionById(
        approval.transactionId,
      );
      final txn = txnResult.value;
      if (txn != null) {
        final isPaidRequest =
            signedApproval.comment?.startsWith(_paidRequestPrefix) ?? false;
        final updatedTxn = txn.copyWith(
          status: isPaidRequest
              ? TransactionStatus.confirmed
              : TransactionStatus.rejected,
          version: txn.version + 1,
        );
        await txnRepo.updateTransaction(updatedTxn);
        await syncEngine.propagateTransaction(updatedTxn);
      }

      await syncEngine.propagateApproval(signedApproval);
      await loadApprovals();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> requestEdit(ApprovalEntity approval, String comment) async {
    try {
      if (approval.comment?.startsWith(_paidRequestPrefix) ?? false) {
        // Edit request is not applicable for paid confirmation requests.
        return;
      }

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
