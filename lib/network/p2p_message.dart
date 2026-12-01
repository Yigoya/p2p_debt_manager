import 'dart:convert';

import 'package:p2p_debt_manager/core/constants/app_constants.dart';

class P2PMessage {
  final String type;
  final String senderId;
  final String senderDeviceId;
  final String protocolVersion;
  final DateTime timestamp;
  final Map<String, dynamic> payload;

  P2PMessage({
    required this.type,
    required this.senderId,
    required this.senderDeviceId,
    this.protocolVersion = AppConstants.protocolVersion,
    DateTime? timestamp,
    required this.payload,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'type': type,
    'sender_id': senderId,
    'sender_device_id': senderDeviceId,
    'protocol_version': protocolVersion,
    'timestamp': timestamp.toIso8601String(),
    'payload': payload,
  };

  factory P2PMessage.fromJson(Map<String, dynamic> json) => P2PMessage(
    type: json['type'] as String,
    senderId: json['sender_id'] as String,
    senderDeviceId: json['sender_device_id'] as String,
    protocolVersion: json['protocol_version'] as String? ?? '1.0',
    timestamp: DateTime.parse(json['timestamp'] as String),
    payload: json['payload'] as Map<String, dynamic>,
  );

  String encode() => jsonEncode(toJson());

  static P2PMessage decode(String data) =>
      P2PMessage.fromJson(jsonDecode(data) as Map<String, dynamic>);

  // Factory methods for specific message types
  factory P2PMessage.handshake({
    required String senderId,
    required String senderDeviceId,
    required String publicKey,
    required String name,
  }) {
    return P2PMessage(
      type: AppConstants.messageTypeHandshake,
      senderId: senderId,
      senderDeviceId: senderDeviceId,
      payload: {'public_key': publicKey, 'name': name},
    );
  }

  factory P2PMessage.syncRequest({
    required String senderId,
    required String senderDeviceId,
    required List<String> knownTransactionIds,
    required int ledgerVersion,
  }) {
    return P2PMessage(
      type: AppConstants.messageTypeSyncRequest,
      senderId: senderId,
      senderDeviceId: senderDeviceId,
      payload: {
        'known_transaction_ids': knownTransactionIds,
        'ledger_version': ledgerVersion,
      },
    );
  }

  factory P2PMessage.syncResponse({
    required String senderId,
    required String senderDeviceId,
    required List<Map<String, dynamic>> transactions,
    required List<Map<String, dynamic>> approvals,
  }) {
    return P2PMessage(
      type: AppConstants.messageTypeSyncResponse,
      senderId: senderId,
      senderDeviceId: senderDeviceId,
      payload: {'transactions': transactions, 'approvals': approvals},
    );
  }

  factory P2PMessage.transaction({
    required String senderId,
    required String senderDeviceId,
    required Map<String, dynamic> transaction,
  }) {
    return P2PMessage(
      type: AppConstants.messageTypeTransaction,
      senderId: senderId,
      senderDeviceId: senderDeviceId,
      payload: {'transaction': transaction},
    );
  }

  factory P2PMessage.approval({
    required String senderId,
    required String senderDeviceId,
    required Map<String, dynamic> approval,
  }) {
    return P2PMessage(
      type: AppConstants.messageTypeApproval,
      senderId: senderId,
      senderDeviceId: senderDeviceId,
      payload: {'approval': approval},
    );
  }

  factory P2PMessage.friendLink({
    required String senderId,
    required String senderDeviceId,
    required String targetDeviceId,
    required String targetPublicKey,
    required String senderName,
    required String senderPublicKey,
  }) {
    return P2PMessage(
      type: AppConstants.messageTypeFriendLink,
      senderId: senderId,
      senderDeviceId: senderDeviceId,
      payload: {
        'target_device_id': targetDeviceId,
        'target_public_key': targetPublicKey,
        'sender_name': senderName,
        'sender_public_key': senderPublicKey,
      },
    );
  }

  factory P2PMessage.ack({
    required String senderId,
    required String senderDeviceId,
    required String originalMessageType,
  }) {
    return P2PMessage(
      type: AppConstants.messageTypeAck,
      senderId: senderId,
      senderDeviceId: senderDeviceId,
      payload: {'original_type': originalMessageType},
    );
  }
}
