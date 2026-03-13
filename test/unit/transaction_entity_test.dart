import 'package:flutter_test/flutter_test.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';

void main() {
  group('TransactionEntity', () {
    test('creates valid entity', () {
      final txn = TransactionEntity(
        id: 'txn1',
        title: 'Lunch',
        amount: 300,
        currency: 'ETB',
        payerId: 'user1',
        participantIds: ['user1', 'user2'],
        splitType: SplitType.equal,
        splitValues: {'user1': 150, 'user2': 150},
        createdAt: DateTime(2024, 1, 1),
        status: TransactionStatus.pending,
        signature: 'sig1',
      );

      expect(txn.id, 'txn1');
      expect(txn.title, 'Lunch');
      expect(txn.amount, 300);
      expect(txn.participantIds.length, 2);
    });

    test('signing payload is deterministic', () {
      final txn = TransactionEntity(
        id: 'txn1',
        title: 'Lunch',
        amount: 300,
        currency: 'ETB',
        payerId: 'user1',
        participantIds: ['user2', 'user1'],
        splitType: SplitType.equal,
        splitValues: {'user1': 150, 'user2': 150},
        createdAt: DateTime(2024, 1, 1),
        status: TransactionStatus.pending,
        signature: '',
      );

      final payload1 = txn.signingPayload;
      final payload2 = txn.signingPayload;

      expect(payload1, equals(payload2));
    });

    test('signing payload sorts participants', () {
      final txn1 = TransactionEntity(
        id: 'txn1',
        title: 'Lunch',
        amount: 300,
        currency: 'ETB',
        payerId: 'user1',
        participantIds: ['user2', 'user1'],
        splitType: SplitType.equal,
        splitValues: {'user1': 150, 'user2': 150},
        createdAt: DateTime(2024, 1, 1),
        status: TransactionStatus.pending,
        signature: '',
      );

      final txn2 = TransactionEntity(
        id: 'txn1',
        title: 'Lunch',
        amount: 300,
        currency: 'ETB',
        payerId: 'user1',
        participantIds: ['user1', 'user2'],
        splitType: SplitType.equal,
        splitValues: {'user1': 150, 'user2': 150},
        createdAt: DateTime(2024, 1, 1),
        status: TransactionStatus.pending,
        signature: '',
      );

      expect(txn1.signingPayload, equals(txn2.signingPayload));
    });

    test('serializes and deserializes correctly', () {
      final txn = TransactionEntity(
        id: 'txn1',
        title: 'Lunch',
        description: 'Team lunch',
        amount: 300,
        currency: 'ETB',
        payerId: 'user1',
        participantIds: ['user1', 'user2'],
        splitType: SplitType.equal,
        splitValues: {'user1': 150, 'user2': 150},
        createdAt: DateTime(2024, 1, 1),
        status: TransactionStatus.pending,
        signature: 'sig1',
        version: 1,
      );

      final json = txn.toJson();
      final deserialized = TransactionEntity.fromJson(json);

      expect(deserialized.id, txn.id);
      expect(deserialized.title, txn.title);
      expect(deserialized.description, txn.description);
      expect(deserialized.amount, txn.amount);
      expect(deserialized.currency, txn.currency);
      expect(deserialized.payerId, txn.payerId);
      expect(deserialized.participantIds, txn.participantIds);
      expect(deserialized.splitType, txn.splitType);
      expect(deserialized.splitValues, txn.splitValues);
      expect(deserialized.status, txn.status);
      expect(deserialized.signature, txn.signature);
      expect(deserialized.version, txn.version);
    });

    test('copyWith creates modified copy', () {
      final original = TransactionEntity(
        id: 'txn1',
        title: 'Lunch',
        amount: 300,
        currency: 'ETB',
        payerId: 'user1',
        participantIds: ['user1', 'user2'],
        splitType: SplitType.equal,
        splitValues: {'user1': 150, 'user2': 150},
        createdAt: DateTime(2024, 1, 1),
        status: TransactionStatus.pending,
        signature: 'sig1',
      );

      final modified = original.copyWith(
        status: TransactionStatus.confirmed,
        signature: 'sig2',
      );

      expect(modified.status, TransactionStatus.confirmed);
      expect(modified.signature, 'sig2');
      expect(modified.id, original.id);
      expect(modified.title, original.title);
    });
  });
}
