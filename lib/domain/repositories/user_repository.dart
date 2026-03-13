import 'package:p2p_debt_manager/core/utils/result.dart';
import 'package:p2p_debt_manager/domain/entities/user_entity.dart';

abstract class UserRepository {
  Future<Result<UserEntity>> getCurrentUser();
  Future<Result<UserEntity>> createUser({
    required String name,
  });
  Future<Result<UserEntity>> updateUser(UserEntity user);
  Future<Result<bool>> hasUser();
}
