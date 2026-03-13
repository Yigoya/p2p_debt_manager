import 'package:flutter_test/flutter_test.dart';
import 'package:p2p_debt_manager/core/constants/app_constants.dart';
import 'package:p2p_debt_manager/network/p2p_message.dart';

void main() {
  group('P2PMessage', () {
    test('encodes and decodes correctly', () {
      final original = P2PMessage(
        type: AppConstants.messageTypeHandshake,
        senderId: 'user1',
        senderDeviceId: 'device1',
        payload: {'public_key': 'abc123', 'name': 'Test User'},
      );

      final encoded = original.encode();
      final decoded = P2PMessage.decode(encoded);

      expect(decoded.type, original.type);
      expect(decoded.senderId, original.senderId);
      expect(decoded.senderDeviceId, original.senderDeviceId);
      expect(decoded.payload['public_key'], 'abc123');
      expect(decoded.payload['name'], 'Test User');
    });

    test('handshake factory creates correct message', () {
      final message = P2PMessage.handshake(
        senderId: 'user1',
        senderDeviceId: 'device1',
        publicKey: 'pubkey123',
        name: 'Test User',
      );

      expect(message.type, AppConstants.messageTypeHandshake);
      expect(message.payload['public_key'], 'pubkey123');
      expect(message.payload['name'], 'Test User');
    });

    test('syncRequest factory creates correct message', () {
      final message = P2PMessage.syncRequest(
        senderId: 'user1',
        senderDeviceId: 'device1',
        knownTransactionIds: ['txn1', 'txn2'],
        ledgerVersion: 5,
      );

      expect(message.type, AppConstants.messageTypeSyncRequest);
      expect(message.payload['known_transaction_ids'], ['txn1', 'txn2']);
      expect(message.payload['ledger_version'], 5);
    });

    test('syncResponse factory creates correct message', () {
      final message = P2PMessage.syncResponse(
        senderId: 'user1',
        senderDeviceId: 'device1',
        transactions: [
          {'id': 'txn3', 'title': 'Test'}
        ],
        approvals: [],
      );

      expect(message.type, AppConstants.messageTypeSyncResponse);
      final txns = message.payload['transactions'] as List;
      expect(txns.length, 1);
    });

    test('transaction factory creates correct message', () {
      final txnData = {'id': 'txn1', 'title': 'Lunch', 'amount': 300};
      final message = P2PMessage.transaction(
        senderId: 'user1',
        senderDeviceId: 'device1',
        transaction: txnData,
      );

      expect(message.type, AppConstants.messageTypeTransaction);
      expect(message.payload['transaction'], txnData);
    });

    test('ack factory creates correct message', () {
      final message = P2PMessage.ack(
        senderId: 'user1',
        senderDeviceId: 'device1',
        originalMessageType: AppConstants.messageTypeTransaction,
      );

      expect(message.type, AppConstants.messageTypeAck);
      expect(message.payload['original_type'],
          AppConstants.messageTypeTransaction);
    });

    test('includes protocol version', () {
      final message = P2PMessage.handshake(
        senderId: 'user1',
        senderDeviceId: 'device1',
        publicKey: 'key',
        name: 'User',
      );

      expect(message.protocolVersion, AppConstants.protocolVersion);
    });

    test('includes timestamp', () {
      final before = DateTime.now();
      final message = P2PMessage.handshake(
        senderId: 'user1',
        senderDeviceId: 'device1',
        publicKey: 'key',
        name: 'User',
      );
      final after = DateTime.now();

      expect(
        message.timestamp.isAfter(before.subtract(const Duration(seconds: 1))),
        isTrue,
      );
      expect(
        message.timestamp.isBefore(after.add(const Duration(seconds: 1))),
        isTrue,
      );
    });
  });
}
