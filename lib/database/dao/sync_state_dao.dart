import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/tables/tables.dart';

part 'sync_state_dao.g.dart';

@DriftAccessor(tables: [SyncStates])
class SyncStateDao extends DatabaseAccessor<AppDatabase>
    with _$SyncStateDaoMixin {
  SyncStateDao(super.db);

  Future<SyncState?> getSyncState(String deviceId) {
    return (select(syncStates)..where((t) => t.deviceId.equals(deviceId)))
        .getSingleOrNull();
  }

  Future<int> upsertSyncState(SyncStatesCompanion state) {
    return into(syncStates).insertOnConflictUpdate(state);
  }

  Future<List<SyncState>> getAllSyncStates() => select(syncStates).get();
}
