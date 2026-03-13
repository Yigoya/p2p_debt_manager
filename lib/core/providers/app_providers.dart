import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/crypto/crypto_service.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/dao/approval_dao.dart';
import 'package:p2p_debt_manager/database/dao/device_dao.dart';
import 'package:p2p_debt_manager/database/dao/friend_dao.dart';
import 'package:p2p_debt_manager/database/dao/sync_state_dao.dart';
import 'package:p2p_debt_manager/database/dao/transaction_dao.dart';
import 'package:p2p_debt_manager/database/dao/user_dao.dart';
import 'package:p2p_debt_manager/domain/repositories/approval_repository.dart';
import 'package:p2p_debt_manager/domain/repositories/friend_repository.dart';
import 'package:p2p_debt_manager/domain/repositories/impl/approval_repository_impl.dart';
import 'package:p2p_debt_manager/domain/repositories/impl/friend_repository_impl.dart';
import 'package:p2p_debt_manager/domain/repositories/impl/transaction_repository_impl.dart';
import 'package:p2p_debt_manager/domain/repositories/impl/user_repository_impl.dart';
import 'package:p2p_debt_manager/domain/repositories/transaction_repository.dart';
import 'package:p2p_debt_manager/domain/repositories/user_repository.dart';
import 'package:p2p_debt_manager/ledger/ledger_engine.dart';
import 'package:p2p_debt_manager/network/discovery_service.dart';
import 'package:p2p_debt_manager/network/socket_service.dart';
import 'package:p2p_debt_manager/sync/sync_engine.dart';
import 'package:p2p_debt_manager/ai/nlp_expense_parser.dart';

// Database
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

// DAOs
final userDaoProvider = Provider<UserDao>((ref) {
  return UserDao(ref.watch(databaseProvider));
});

final friendDaoProvider = Provider<FriendDao>((ref) {
  return FriendDao(ref.watch(databaseProvider));
});

final transactionDaoProvider = Provider<TransactionDao>((ref) {
  return TransactionDao(ref.watch(databaseProvider));
});

final approvalDaoProvider = Provider<ApprovalDao>((ref) {
  return ApprovalDao(ref.watch(databaseProvider));
});

final deviceDaoProvider = Provider<DeviceDao>((ref) {
  return DeviceDao(ref.watch(databaseProvider));
});

final syncStateDaoProvider = Provider<SyncStateDao>((ref) {
  return SyncStateDao(ref.watch(databaseProvider));
});

// Services
final cryptoServiceProvider = Provider<CryptoService>((ref) {
  return CryptoService();
});

final discoveryServiceProvider = Provider<DiscoveryService>((ref) {
  final service = DiscoveryService();
  ref.onDispose(() => service.dispose());
  return service;
});

final socketServiceProvider = Provider<SocketService>((ref) {
  final service = SocketService();
  ref.onDispose(() => service.dispose());
  return service;
});

final ledgerEngineProvider = Provider<LedgerEngine>((ref) {
  return LedgerEngine();
});

final nlpParserProvider = Provider<NlpExpenseParser>((ref) {
  return NlpExpenseParser();
});

// Repositories
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl(
    userDao: ref.watch(userDaoProvider),
    cryptoService: ref.watch(cryptoServiceProvider),
  );
});

final friendRepositoryProvider = Provider<FriendRepository>((ref) {
  return FriendRepositoryImpl(
    friendDao: ref.watch(friendDaoProvider),
  );
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl(
    transactionDao: ref.watch(transactionDaoProvider),
  );
});

final approvalRepositoryProvider = Provider<ApprovalRepository>((ref) {
  return ApprovalRepositoryImpl(
    approvalDao: ref.watch(approvalDaoProvider),
  );
});

// Sync Engine
final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    socketService: ref.watch(socketServiceProvider),
    discoveryService: ref.watch(discoveryServiceProvider),
    cryptoService: ref.watch(cryptoServiceProvider),
  );
  ref.onDispose(() => engine.dispose());
  return engine;
});
