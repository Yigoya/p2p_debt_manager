import 'package:p2p_debt_manager/core/utils/result.dart';
import 'package:p2p_debt_manager/domain/entities/friend_entity.dart';

abstract class FriendRepository {
  Future<Result<List<FriendEntity>>> getAllFriends();
  Future<Result<FriendEntity>> getFriendById(String id);
  Future<Result<FriendEntity>> addFriend(FriendEntity friend);
  Future<Result<void>> removeFriend(String id);
  Future<Result<FriendEntity?>> getFriendByPublicKey(String publicKey);
  Stream<List<FriendEntity>> watchAllFriends();
}
