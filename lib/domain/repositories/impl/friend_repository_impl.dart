import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/core/errors/failures.dart';
import 'package:p2p_debt_manager/core/utils/logger.dart';
import 'package:p2p_debt_manager/core/utils/result.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/dao/friend_dao.dart';
import 'package:p2p_debt_manager/domain/entities/friend_entity.dart';
import 'package:p2p_debt_manager/domain/repositories/friend_repository.dart';

class FriendRepositoryImpl implements FriendRepository {
  final FriendDao _friendDao;

  FriendRepositoryImpl({required FriendDao friendDao})
      : _friendDao = friendDao;

  @override
  Future<Result<List<FriendEntity>>> getAllFriends() async {
    try {
      final friends = await _friendDao.getAllFriends();
      return Success(friends.map(_mapToEntity).toList());
    } catch (e) {
      appLogger.e('Failed to get friends', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<FriendEntity>> getFriendById(String id) async {
    try {
      final friend = await _friendDao.getFriendById(id);
      return Success(_mapToEntity(friend));
    } catch (e) {
      appLogger.e('Failed to get friend', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<FriendEntity>> addFriend(FriendEntity friend) async {
    try {
      final companion = FriendsCompanion(
        id: Value(friend.id),
        name: Value(friend.name),
        publicKey: Value(friend.publicKey),
        deviceId: Value(friend.deviceId),
        createdAt: Value(friend.createdAt),
      );
      await _friendDao.insertFriend(companion);
      return Success(friend);
    } catch (e) {
      appLogger.e('Failed to add friend', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<void>> removeFriend(String id) async {
    try {
      await _friendDao.deleteFriendById(id);
      return const Success(null);
    } catch (e) {
      appLogger.e('Failed to remove friend', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<FriendEntity?>> getFriendByPublicKey(String publicKey) async {
    try {
      final friend = await _friendDao.getFriendByPublicKey(publicKey);
      return Success(friend != null ? _mapToEntity(friend) : null);
    } catch (e) {
      appLogger.e('Failed to get friend by public key', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Stream<List<FriendEntity>> watchAllFriends() {
    return _friendDao.watchAllFriends().map(
          (friends) => friends.map(_mapToEntity).toList(),
        );
  }

  FriendEntity _mapToEntity(dynamic friend) {
    return FriendEntity(
      id: friend.id as String,
      name: friend.name as String,
      publicKey: friend.publicKey as String,
      deviceId: friend.deviceId as String,
      createdAt: friend.createdAt as DateTime,
    );
  }
}
