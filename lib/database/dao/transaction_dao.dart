import 'package:drift/drift.dart';
import 'package:p2p_debt_manager/database/app_database.dart';
import 'package:p2p_debt_manager/database/tables/tables.dart';

part 'transaction_dao.g.dart';

@DriftAccessor(tables: [Transactions, TransactionParticipants])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  Future<List<Transaction>> getAllTransactions() =>
      select(transactions).get();

  Stream<List<Transaction>> watchAllTransactions() =>
      select(transactions).watch();

  Future<Transaction> getTransactionById(String id) {
    return (select(transactions)..where((t) => t.id.equals(id))).getSingle();
  }

  Future<int> insertTransaction(TransactionsCompanion txn) {
    return into(transactions).insert(txn);
  }

  Future<bool> updateTransaction(TransactionsCompanion txn) {
    return update(transactions).replace(Transaction(
      id: txn.id.value,
      title: txn.title.value,
      description: txn.description.value,
      amount: txn.amount.value,
      currency: txn.currency.value,
      payerId: txn.payerId.value,
      splitType: txn.splitType.value,
      splitValuesJson: txn.splitValuesJson.value,
      createdAt: txn.createdAt.value,
      status: txn.status.value,
      signature: txn.signature.value,
      version: txn.version.value,
    ));
  }

  Future<int> deleteTransactionById(String id) {
    return (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  Future<List<Transaction>> getTransactionsByStatus(String status) {
    return (select(transactions)..where((t) => t.status.equals(status))).get();
  }

  Stream<List<Transaction>> watchTransactionsByStatus(String status) {
    return (select(transactions)..where((t) => t.status.equals(status)))
        .watch();
  }

  Future<List<String>> getAllTransactionIds() async {
    final results = await (selectOnly(transactions)
          ..addColumns([transactions.id]))
        .get();
    return results.map((row) => row.read(transactions.id)!).toList();
  }

  Future<List<Transaction>> getTransactionsByIds(List<String> ids) {
    return (select(transactions)..where((t) => t.id.isIn(ids))).get();
  }

  // Participants
  Future<List<TransactionParticipant>> getParticipants(String transactionId) {
    return (select(transactionParticipants)
          ..where((t) => t.transactionId.equals(transactionId)))
        .get();
  }

  Future<int> insertParticipant(TransactionParticipantsCompanion participant) {
    return into(transactionParticipants).insert(participant);
  }

  Future<int> deleteParticipants(String transactionId) {
    return (delete(transactionParticipants)
          ..where((t) => t.transactionId.equals(transactionId)))
        .go();
  }

  Future<List<Transaction>> getTransactionsByUserId(String userId) {
    return (select(transactions)
          ..where((t) => t.payerId.equals(userId)))
        .get();
  }
}
