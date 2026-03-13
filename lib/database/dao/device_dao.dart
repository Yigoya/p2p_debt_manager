import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/tables/tables.dart';

part 'device_dao.g.dart';

@DriftAccessor(tables: [Devices])
class DeviceDao extends DatabaseAccessor<AppDatabase> with _$DeviceDaoMixin {
  DeviceDao(super.db);

  Future<List<Device>> getAllDevices() => select(devices).get();

  Future<Device?> getDeviceById(String id) {
    return (select(devices)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<int> upsertDevice(DevicesCompanion device) {
    return into(devices).insertOnConflictUpdate(device);
  }

  Future<int> deleteDevice(String id) {
    return (delete(devices)..where((t) => t.id.equals(id))).go();
  }
}
