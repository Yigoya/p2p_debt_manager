import 'package:p2p_debt_manager/core/utils/result.dart';
import 'package:p2p_debt_manager/domain/entities/sync_state_entity.dart';

abstract class SyncRepository {
  Future<Result<SyncStateEntity>> getSyncState(String deviceId);
  Future<Result<void>> updateSyncState(SyncStateEntity state);
  Future<Result<List<SyncStateEntity>>> getAllSyncStates();
}
