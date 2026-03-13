import 'package:p2p_debt_manager/core/utils/result.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';

abstract class TransactionRepository {
  Future<Result<List<TransactionEntity>>> getAllTransactions();
  Future<Result<TransactionEntity>> getTransactionById(String id);
  Future<Result<TransactionEntity>> createTransaction(
      TransactionEntity transaction);
  Future<Result<TransactionEntity>> updateTransaction(
      TransactionEntity transaction);
  Future<Result<void>> deleteTransaction(String id);
  Future<Result<List<TransactionEntity>>> getTransactionsByUserId(
      String userId);
  Future<Result<List<TransactionEntity>>> getPendingTransactions();
  Future<Result<List<TransactionEntity>>> getConfirmedTransactions();
  Future<Result<List<String>>> getAllTransactionIds();
  Future<Result<List<TransactionEntity>>> getTransactionsByIds(
      List<String> ids);
  Stream<List<TransactionEntity>> watchAllTransactions();
  Stream<List<TransactionEntity>> watchPendingTransactions();
}
