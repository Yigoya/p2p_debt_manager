import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/core/errors/failures.dart';
import 'package:p2p_debt_manager/core/utils/logger.dart';
import 'package:p2p_debt_manager/core/utils/result.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/dao/approval_dao.dart';
import 'package:p2p_debt_manager/domain/entities/approval_entity.dart';
import 'package:p2p_debt_manager/domain/repositories/approval_repository.dart';

class ApprovalRepositoryImpl implements ApprovalRepository {
  final ApprovalDao _approvalDao;

  ApprovalRepositoryImpl({required ApprovalDao approvalDao})
      : _approvalDao = approvalDao;

  @override
  Future<Result<List<ApprovalEntity>>> getApprovalsByTransactionId(
      String transactionId) async {
    try {
      final approvals =
          await _approvalDao.getApprovalsByTransactionId(transactionId);
      return Success(approvals.map(_mapToEntity).toList());
    } catch (e) {
      appLogger.e('Failed to get approvals', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<ApprovalEntity>> createApproval(
      ApprovalEntity approval) async {
    try {
      final companion = ApprovalsCompanion(
        id: Value(approval.id),
        transactionId: Value(approval.transactionId),
        participantId: Value(approval.participantId),
        status: Value(approval.status.name),
        comment: Value(approval.comment),
        createdAt: Value(approval.createdAt),
        updatedAt: Value(approval.updatedAt),
        signature: Value(approval.signature),
      );
      await _approvalDao.insertApproval(companion);
      return Success(approval);
    } catch (e) {
      appLogger.e('Failed to create approval', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<ApprovalEntity>> updateApproval(
      ApprovalEntity approval) async {
    try {
      final dbApproval = Approval(
        id: approval.id,
        transactionId: approval.transactionId,
        participantId: approval.participantId,
        status: approval.status.name,
        comment: approval.comment,
        createdAt: approval.createdAt,
        updatedAt: approval.updatedAt,
        signature: approval.signature,
      );
      await _approvalDao.updateApproval(dbApproval);
      return Success(approval);
    } catch (e) {
      appLogger.e('Failed to update approval', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<List<ApprovalEntity>>> getPendingApprovalsForUser(
      String userId) async {
    try {
      final approvals =
          await _approvalDao.getPendingApprovalsForUser(userId);
      return Success(approvals.map(_mapToEntity).toList());
    } catch (e) {
      appLogger.e('Failed to get pending approvals', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Stream<List<ApprovalEntity>> watchPendingApprovalsForUser(String userId) {
    return _approvalDao.watchPendingApprovalsForUser(userId).map(
          (approvals) => approvals.map(_mapToEntity).toList(),
        );
  }

  ApprovalEntity _mapToEntity(dynamic approval) {
    return ApprovalEntity(
      id: approval.id as String,
      transactionId: approval.transactionId as String,
      participantId: approval.participantId as String,
      status: ApprovalStatus.values.byName(approval.status as String),
      comment: approval.comment as String?,
      createdAt: approval.createdAt as DateTime,
      updatedAt: approval.updatedAt as DateTime,
      signature: approval.signature as String,
    );
  }
}
