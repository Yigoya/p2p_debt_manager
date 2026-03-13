import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/tables/tables.dart';

part 'user_dao.g.dart';

@DriftAccessor(tables: [Users])
class UserDao extends DatabaseAccessor<AppDatabase> with _$UserDaoMixin {
  UserDao(super.db);

  Future<User?> getCurrentUser() async {
    return (select(users)..limit(1)).getSingleOrNull();
  }

  Future<int> insertUser(UsersCompanion user) {
    return into(users).insert(user);
  }

  Future<bool> updateUser(UsersCompanion user) {
    return update(users).replace(User(
      id: user.id.value,
      name: user.name.value,
      publicKey: user.publicKey.value,
      privateKey: user.privateKey.value,
      deviceId: user.deviceId.value,
      createdAt: user.createdAt.value,
    ));
  }

  Future<bool> hasUser() async {
    final result = await (select(users)..limit(1)).getSingleOrNull();
    return result != null;
  }
}
