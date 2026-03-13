import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/tables/tables.dart';

part 'friend_dao.g.dart';

@DriftAccessor(tables: [Friends])
class FriendDao extends DatabaseAccessor<AppDatabase> with _$FriendDaoMixin {
  FriendDao(super.db);

  Future<List<Friend>> getAllFriends() => select(friends).get();

  Stream<List<Friend>> watchAllFriends() => select(friends).watch();

  Future<Friend> getFriendById(String id) {
    return (select(friends)..where((t) => t.id.equals(id))).getSingle();
  }

  Future<Friend?> getFriendByPublicKey(String publicKey) {
    return (select(friends)..where((t) => t.publicKey.equals(publicKey)))
        .getSingleOrNull();
  }

  Future<int> insertFriend(FriendsCompanion friend) {
    return into(friends).insert(friend);
  }

  Future<int> deleteFriendById(String id) {
    return (delete(friends)..where((t) => t.id.equals(id))).go();
  }
}
