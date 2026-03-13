import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/core/errors/failures.dart';
import 'package:p2p_debt_manager/core/utils/id_generator.dart';
import 'package:p2p_debt_manager/core/utils/logger.dart';
import 'package:p2p_debt_manager/core/utils/result.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/dao/transaction_dao.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';
import 'package:p2p_debt_manager/domain/repositories/transaction_repository.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final TransactionDao _transactionDao;

  TransactionRepositoryImpl({required TransactionDao transactionDao})
      : _transactionDao = transactionDao;

  @override
  Future<Result<List<TransactionEntity>>> getAllTransactions() async {
    try {
      final transactions = await _transactionDao.getAllTransactions();
      final entities = <TransactionEntity>[];
      for (final txn in transactions) {
        final participants = await _transactionDao.getParticipants(txn.id);
        entities.add(_mapToEntity(txn, participants));
      }
      return Success(entities);
    } catch (e) {
      appLogger.e('Failed to get transactions', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<TransactionEntity>> getTransactionById(String id) async {
    try {
      final txn = await _transactionDao.getTransactionById(id);
      final participants = await _transactionDao.getParticipants(id);
      return Success(_mapToEntity(txn, participants));
    } catch (e) {
      appLogger.e('Failed to get transaction', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<TransactionEntity>> createTransaction(
      TransactionEntity transaction) async {
    try {
      final splitValuesJson = jsonEncode(transaction.splitValues);

      final companion = TransactionsCompanion(
        id: Value(transaction.id),
        title: Value(transaction.title),
        description: Value(transaction.description),
        amount: Value(transaction.amount),
        currency: Value(transaction.currency),
        payerId: Value(transaction.payerId),
        splitType: Value(transaction.splitType.name),
        splitValuesJson: Value(splitValuesJson),
        createdAt: Value(transaction.createdAt),
        status: Value(transaction.status.name),
        signature: Value(transaction.signature),
        version: Value(transaction.version),
      );

      await _transactionDao.insertTransaction(companion);

      // Insert participants
      for (final participantId in transaction.participantIds) {
        final participantCompanion = TransactionParticipantsCompanion(
          id: Value(IdGenerator.generate()),
          transactionId: Value(transaction.id),
          participantId: Value(participantId),
        );
        await _transactionDao.insertParticipant(participantCompanion);
      }

      return Success(transaction);
    } catch (e) {
      appLogger.e('Failed to create transaction', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<TransactionEntity>> updateTransaction(
      TransactionEntity transaction) async {
    try {
      final splitValuesJson = jsonEncode(transaction.splitValues);

      final companion = TransactionsCompanion(
        id: Value(transaction.id),
        title: Value(transaction.title),
        description: Value(transaction.description),
        amount: Value(transaction.amount),
        currency: Value(transaction.currency),
        payerId: Value(transaction.payerId),
        splitType: Value(transaction.splitType.name),
        splitValuesJson: Value(splitValuesJson),
        createdAt: Value(transaction.createdAt),
        status: Value(transaction.status.name),
        signature: Value(transaction.signature),
        version: Value(transaction.version),
      );

      await _transactionDao.updateTransaction(companion);
      return Success(transaction);
    } catch (e) {
      appLogger.e('Failed to update transaction', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<void>> deleteTransaction(String id) async {
    try {
      await _transactionDao.deleteParticipants(id);
      await _transactionDao.deleteTransactionById(id);
      return const Success(null);
    } catch (e) {
      appLogger.e('Failed to delete transaction', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<List<TransactionEntity>>> getTransactionsByUserId(
      String userId) async {
    try {
      final transactions =
          await _transactionDao.getTransactionsByUserId(userId);
      final entities = <TransactionEntity>[];
      for (final txn in transactions) {
        final participants = await _transactionDao.getParticipants(txn.id);
        entities.add(_mapToEntity(txn, participants));
      }
      return Success(entities);
    } catch (e) {
      appLogger.e('Failed to get user transactions', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<List<TransactionEntity>>> getPendingTransactions() async {
    try {
      final transactions =
          await _transactionDao.getTransactionsByStatus('pending');
      final entities = <TransactionEntity>[];
      for (final txn in transactions) {
        final participants = await _transactionDao.getParticipants(txn.id);
        entities.add(_mapToEntity(txn, participants));
      }
      return Success(entities);
    } catch (e) {
      appLogger.e('Failed to get pending transactions', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<List<TransactionEntity>>> getConfirmedTransactions() async {
    try {
      final transactions =
          await _transactionDao.getTransactionsByStatus('confirmed');
      final entities = <TransactionEntity>[];
      for (final txn in transactions) {
        final participants = await _transactionDao.getParticipants(txn.id);
        entities.add(_mapToEntity(txn, participants));
      }
      return Success(entities);
    } catch (e) {
      appLogger.e('Failed to get confirmed transactions', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<List<String>>> getAllTransactionIds() async {
    try {
      final ids = await _transactionDao.getAllTransactionIds();
      return Success(ids);
    } catch (e) {
      appLogger.e('Failed to get transaction IDs', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Result<List<TransactionEntity>>> getTransactionsByIds(
      List<String> ids) async {
    try {
      final transactions = await _transactionDao.getTransactionsByIds(ids);
      final entities = <TransactionEntity>[];
      for (final txn in transactions) {
        final participants = await _transactionDao.getParticipants(txn.id);
        entities.add(_mapToEntity(txn, participants));
      }
      return Success(entities);
    } catch (e) {
      appLogger.e('Failed to get transactions by IDs', error: e);
      return Error(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Stream<List<TransactionEntity>> watchAllTransactions() {
    return _transactionDao.watchAllTransactions().asyncMap((transactions) async {
      final entities = <TransactionEntity>[];
      for (final txn in transactions) {
        final participants = await _transactionDao.getParticipants(txn.id);
        entities.add(_mapToEntity(txn, participants));
      }
      return entities;
    });
  }

  @override
  Stream<List<TransactionEntity>> watchPendingTransactions() {
    return _transactionDao
        .watchTransactionsByStatus('pending')
        .asyncMap((transactions) async {
      final entities = <TransactionEntity>[];
      for (final txn in transactions) {
        final participants = await _transactionDao.getParticipants(txn.id);
        entities.add(_mapToEntity(txn, participants));
      }
      return entities;
    });
  }

  TransactionEntity _mapToEntity(dynamic txn, List<dynamic> participants) {
    final splitValues = Map<String, double>.from(
      (jsonDecode(txn.splitValuesJson as String) as Map).map(
        (k, v) => MapEntry(k as String, (v as num).toDouble()),
      ),
    );

    final participantIds =
        participants.map((p) => p.participantId as String).toList();

    return TransactionEntity(
      id: txn.id as String,
      title: txn.title as String,
      description: txn.description as String?,
      amount: txn.amount as double,
      currency: txn.currency as String,
      payerId: txn.payerId as String,
      participantIds: participantIds,
      splitType: SplitType.values.byName(txn.splitType as String),
      splitValues: splitValues,
      createdAt: txn.createdAt as DateTime,
      status: TransactionStatus.values.byName(txn.status as String),
      signature: txn.signature as String,
      version: txn.version as int,
    );
  }
}
