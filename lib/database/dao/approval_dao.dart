import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/tables/tables.dart';

part 'approval_dao.g.dart';

@DriftAccessor(tables: [Approvals])
class ApprovalDao extends DatabaseAccessor<AppDatabase>
    with _$ApprovalDaoMixin {
  ApprovalDao(super.db);

  Future<List<Approval>> getApprovalsByTransactionId(String transactionId) {
    return (select(approvals)
          ..where((t) => t.transactionId.equals(transactionId)))
        .get();
  }

  Future<int> insertApproval(ApprovalsCompanion approval) {
    return into(approvals).insert(approval);
  }

  Future<bool> updateApproval(Approval approval) {
    return update(approvals).replace(approval);
  }

  Future<List<Approval>> getPendingApprovalsForUser(String userId) {
    return (select(approvals)
          ..where(
              (t) => t.participantId.equals(userId) & t.status.equals('pending')))
        .get();
  }

  Stream<List<Approval>> watchPendingApprovalsForUser(String userId) {
    return (select(approvals)
          ..where(
              (t) => t.participantId.equals(userId) & t.status.equals('pending')))
        .watch();
  }
}
