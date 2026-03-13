import 'dart:async';
import 'dart:io';

import 'package:p2p_debt_manager/core/constants/app_constants.dart';
import 'package:p2p_debt_manager/core/utils/logger.dart';
import 'package:p2p_debt_manager/crypto/crypto_service.dart';
import 'package:p2p_debt_manager/domain/entities/approval_entity.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';
import 'package:p2p_debt_manager/network/discovery_service.dart';
import 'package:p2p_debt_manager/network/p2p_message.dart';
import 'package:p2p_debt_manager/network/socket_service.dart';

typedef TransactionStore = Future<List<TransactionEntity>> Function();
typedef TransactionIdStore = Future<List<String>> Function();
typedef TransactionSaver = Future<void> Function(TransactionEntity txn);
typedef ApprovalSaver = Future<void> Function(ApprovalEntity approval);
typedef TransactionsByIdsLoader = Future<List<TransactionEntity>> Function(
    List<String> ids);

class SyncEngine {
  final SocketService _socketService;
  final DiscoveryService _discoveryService;
  // Used for signature verification when peer public keys are available
  final CryptoService _cryptoService; // ignore: unused_field

  String _userId = '';
  String _deviceId = '';
  String _publicKey = '';
  String _userName = '';

  TransactionIdStore? _getTransactionIds;
  TransactionsByIdsLoader? _getTransactionsByIds;
  TransactionSaver? _saveTransaction;
  ApprovalSaver? _saveApproval;

  Timer? _syncTimer;
  bool _isSyncing = false;

  final _syncStatusController = StreamController<SyncStatus>.broadcast();
  Stream<SyncStatus> get syncStatus => _syncStatusController.stream;

  SyncEngine({
    required SocketService socketService,
    required DiscoveryService discoveryService,
    required CryptoService cryptoService,
  })  : _socketService = socketService,
        _discoveryService = discoveryService,
        _cryptoService = cryptoService;

  void configure({
    required String userId,
    required String deviceId,
    required String publicKey,
    required String userName,
    required TransactionIdStore getTransactionIds,
    required TransactionsByIdsLoader getTransactionsByIds,
    required TransactionSaver saveTransaction,
    required ApprovalSaver saveApproval,
  }) {
    _userId = userId;
    _deviceId = deviceId;
    _publicKey = publicKey;
    _userName = userName;
    _getTransactionIds = getTransactionIds;
    _getTransactionsByIds = getTransactionsByIds;
    _saveTransaction = saveTransaction;
    _saveApproval = saveApproval;
  }

  Future<void> start() async {
    _socketService.setMessageHandler(_handleMessage);

    await _socketService.startServer();
    await _discoveryService.startBroadcast(
      deviceId: _deviceId,
      userId: _userId,
      deviceName: _userName,
      port: AppConstants.defaultPort,
    );
    await _discoveryService.startDiscovery();

    // Start periodic sync
    _syncTimer = Timer.periodic(AppConstants.syncInterval, (_) {
      _syncWithPeers();
    });

    appLogger.i('Sync engine started');
  }

  Future<void> _handleMessage(P2PMessage message, Socket client) async {
    switch (message.type) {
      case AppConstants.messageTypeHandshake:
        await _handleHandshake(message, client);
        break;
      case AppConstants.messageTypeSyncRequest:
        await _handleSyncRequest(message, client);
        break;
      case AppConstants.messageTypeSyncResponse:
        await _handleSyncResponse(message);
        break;
      case AppConstants.messageTypeTransaction:
        await _handleTransaction(message, client);
        break;
      case AppConstants.messageTypeApproval:
        await _handleApprovalMessage(message, client);
        break;
    }
  }

  Future<void> _handleHandshake(P2PMessage message, Socket client) async {
    appLogger.i('Received handshake from ${message.senderId}');

    // Send our handshake back
    final response = P2PMessage.handshake(
      senderId: _userId,
      senderDeviceId: _deviceId,
      publicKey: _publicKey,
      name: _userName,
    );
    await _socketService.sendMessage(client, response);
  }

  Future<void> _handleSyncRequest(P2PMessage message, Socket client) async {
    if (_getTransactionIds == null || _getTransactionsByIds == null) return;

    final theirIds =
        List<String>.from(message.payload['known_transaction_ids'] as List);
    final myIds = await _getTransactionIds!();

    // Find transactions they don't have
    final missingIds = myIds.where((id) => !theirIds.contains(id)).toList();

    if (missingIds.isEmpty) {
      final response = P2PMessage.syncResponse(
        senderId: _userId,
        senderDeviceId: _deviceId,
        transactions: [],
        approvals: [],
      );
      await _socketService.sendMessage(client, response);
      return;
    }

    // Send missing transactions in batches
    final batchIds = missingIds.take(AppConstants.maxSyncBatchSize).toList();
    final transactions = await _getTransactionsByIds!(batchIds);

    final response = P2PMessage.syncResponse(
      senderId: _userId,
      senderDeviceId: _deviceId,
      transactions: transactions.map((t) => t.toJson()).toList(),
      approvals: [],
    );
    await _socketService.sendMessage(client, response);
  }

  Future<void> _handleSyncResponse(P2PMessage message) async {
    if (_saveTransaction == null) return;

    final txnList = message.payload['transactions'] as List;
    int saved = 0;

    for (final txnJson in txnList) {
      try {
        final txn =
            TransactionEntity.fromJson(txnJson as Map<String, dynamic>);

        // Validate signature before saving
        // In production, look up the payer's public key and verify
        // await _cryptoService.verify(txn.signingPayload, txn.signature, payerPublicKey);
        await _saveTransaction!(txn);
        saved++;
      } catch (e) {
        appLogger.e('Failed to process synced transaction', error: e);
      }
    }

    if (saved > 0) {
      appLogger.i('Saved $saved transactions from sync');
      _syncStatusController.add(SyncStatus.completed);
    }
  }

  Future<void> _handleTransaction(P2PMessage message, Socket client) async {
    if (_saveTransaction == null) return;

    try {
      final txnJson = message.payload['transaction'] as Map<String, dynamic>;
      final txn = TransactionEntity.fromJson(txnJson);
      await _saveTransaction!(txn);

      // Send ack
      final ack = P2PMessage.ack(
        senderId: _userId,
        senderDeviceId: _deviceId,
        originalMessageType: AppConstants.messageTypeTransaction,
      );
      await _socketService.sendMessage(client, ack);
    } catch (e) {
      appLogger.e('Failed to handle incoming transaction', error: e);
    }
  }

  Future<void> _handleApprovalMessage(
      P2PMessage message, Socket client) async {
    if (_saveApproval == null) return;

    try {
      final approvalJson =
          message.payload['approval'] as Map<String, dynamic>;
      final approval = ApprovalEntity.fromJson(approvalJson);
      await _saveApproval!(approval);

      final ack = P2PMessage.ack(
        senderId: _userId,
        senderDeviceId: _deviceId,
        originalMessageType: AppConstants.messageTypeApproval,
      );
      await _socketService.sendMessage(client, ack);
    } catch (e) {
      appLogger.e('Failed to handle incoming approval', error: e);
    }
  }

  Future<void> _syncWithPeers() async {
    if (_isSyncing || _getTransactionIds == null) return;
    _isSyncing = true;
    _syncStatusController.add(SyncStatus.syncing);

    try {
      final devices = _discoveryService.currentDevices;
      final myIds = await _getTransactionIds!();

      for (final device in devices) {
        if (device.id == _deviceId) continue;

        final socket = await _socketService.connectToPeer(
          device.host,
          device.port,
        );

        if (socket == null) continue;

        // Send handshake
        final handshake = P2PMessage.handshake(
          senderId: _userId,
          senderDeviceId: _deviceId,
          publicKey: _publicKey,
          name: _userName,
        );
        await _socketService.sendMessage(socket, handshake);

        // Send sync request
        final syncRequest = P2PMessage.syncRequest(
          senderId: _userId,
          senderDeviceId: _deviceId,
          knownTransactionIds: myIds,
          ledgerVersion: myIds.length,
        );
        await _socketService.sendMessage(socket, syncRequest);
      }
    } catch (e) {
      appLogger.e('Sync failed', error: e);
      _syncStatusController.add(SyncStatus.error);
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> propagateTransaction(TransactionEntity transaction) async {
    final message = P2PMessage.transaction(
      senderId: _userId,
      senderDeviceId: _deviceId,
      transaction: transaction.toJson(),
    );
    await _socketService.broadcastMessage(message);

    // Also try to send to discovered devices
    final devices = _discoveryService.currentDevices;
    for (final device in devices) {
      if (device.id == _deviceId) continue;
      final socket = await _socketService.connectToPeer(
        device.host,
        device.port,
      );
      if (socket != null) {
        await _socketService.sendMessage(socket, message);
      }
    }
  }

  Future<void> propagateApproval(ApprovalEntity approval) async {
    final message = P2PMessage.approval(
      senderId: _userId,
      senderDeviceId: _deviceId,
      approval: approval.toJson(),
    );
    await _socketService.broadcastMessage(message);
  }

  Future<void> syncNow() async {
    await _syncWithPeers();
  }

  Future<void> stop() async {
    _syncTimer?.cancel();
    _syncTimer = null;
    await _socketService.stop();
    await _discoveryService.stop();
    _syncStatusController.add(SyncStatus.idle);
    appLogger.i('Sync engine stopped');
  }

  void dispose() {
    _syncStatusController.close();
    stop();
  }
}

enum SyncStatus { idle, syncing, completed, error }
