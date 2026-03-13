import 'package:p2p_debt_manager/core/utils/result.dart';
import 'package:p2p_debt_manager/domain/entities/approval_entity.dart';

abstract class ApprovalRepository {
  Future<Result<List<ApprovalEntity>>> getApprovalsByTransactionId(
      String transactionId);
  Future<Result<ApprovalEntity>> createApproval(ApprovalEntity approval);
  Future<Result<ApprovalEntity>> updateApproval(ApprovalEntity approval);
  Future<Result<List<ApprovalEntity>>> getPendingApprovalsForUser(
      String userId);
  Stream<List<ApprovalEntity>> watchPendingApprovalsForUser(String userId);
}
