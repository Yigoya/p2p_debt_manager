import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/core/errors/failures.dart';
import 'package:p2p_debt_manager/core/utils/id_generator.dart';
import 'package:p2p_debt_manager/core/utils/logger.dart';
import 'package:p2p_debt_manager/core/utils/result.dart';
import 'package:p2p_debt_manager/crypto/crypto_service.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/dao/user_dao.dart';
import 'package:p2p_debt_manager/domain/entities/user_entity.dart';
import 'package:p2p_debt_manager/domain/repositories/user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  final UserDao _userDao;
  final CryptoService _cryptoService;

  UserRepositoryImpl({
    required UserDao userDao,
    required CryptoService cryptoService,
  })  : _userDao = userDao,
        _cryptoService = cryptoService;

  @override
  Future<Result<UserEntity>> getCurrentUser() async {
    try {
      final user = await _userDao.getCurrentUser();
      if (user == null) {
        return const Error(DatabaseFailure(message: 'No user found'));
      }
      return Success(_mapToEntity(user));
    } catch (e) {
      appLogger.e('Failed to get current user', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<UserEntity>> createUser({required String name}) async {
    try {
      final keyPair = await _cryptoService.generateKeyPair();
      final id = IdGenerator.generate();
      final deviceId = IdGenerator.generate();
      final now = DateTime.now();

      final companion = UsersCompanion(
        id: Value(id),
        name: Value(name),
        publicKey: Value(keyPair.publicKey),
        privateKey: Value(keyPair.privateKey),
        deviceId: Value(deviceId),
        createdAt: Value(now),
      );

      await _userDao.insertUser(companion);

      return Success(UserEntity(
        id: id,
        name: name,
        publicKey: keyPair.publicKey,
        privateKey: keyPair.privateKey,
        deviceId: deviceId,
        createdAt: now,
      ));
    } catch (e) {
      appLogger.e('Failed to create user', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<UserEntity>> updateUser(UserEntity user) async {
    try {
      final companion = UsersCompanion(
        id: Value(user.id),
        name: Value(user.name),
        publicKey: Value(user.publicKey),
        privateKey: Value(user.privateKey),
        deviceId: Value(user.deviceId),
        createdAt: Value(user.createdAt),
      );

      await _userDao.updateUser(companion);
      return Success(user);
    } catch (e) {
      appLogger.e('Failed to update user', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<bool>> hasUser() async {
    try {
      final result = await _userDao.hasUser();
      return Success(result);
    } catch (e) {
      appLogger.e('Failed to check user existence', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  UserEntity _mapToEntity(dynamic user) {
    return UserEntity(
      id: user.id as String,
      name: user.name as String,
      publicKey: user.publicKey as String,
      privateKey: user.privateKey as String,
      deviceId: user.deviceId as String,
      createdAt: user.createdAt as DateTime,
    );
  }
}
