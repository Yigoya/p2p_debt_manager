import 'dart:async';
import 'dart:io';

import 'package:p2p_debt_manager/core/constants/app_constants.dart';
import 'package:p2p_debt_manager/core/utils/logger.dart';
import 'package:p2p_debt_manager/crypto/crypto_service.dart';
import 'package:p2p_debt_manager/domain/entities/approval_entity.dart';
import 'package:p2p_debt_manager/domain/entities/device_entity.dart';
import 'package:p2p_debt_manager/domain/entities/friend_entity.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';
import 'package:p2p_debt_manager/network/discovery_service.dart';
import 'package:p2p_debt_manager/network/p2p_message.dart';
import 'package:p2p_debt_manager/network/socket_service.dart';

typedef TransactionStore = Future<List<TransactionEntity>> Function();
typedef TransactionIdStore = Future<List<String>> Function();
typedef TransactionSaver = Future<void> Function(TransactionEntity txn);
typedef ApprovalSaver = Future<void> Function(ApprovalEntity approval);
typedef TransactionsByIdsLoader =
    Future<List<TransactionEntity>> Function(List<String> ids);
typedef TransactionByIdLoader = Future<TransactionEntity?> Function(String id);
typedef TransactionUpdater = Future<void> Function(TransactionEntity txn);
typedef ApprovalsByTransactionLoader =
    Future<List<ApprovalEntity>> Function(String transactionId);
typedef FriendSaver = Future<void> Function(FriendEntity friend);

class SyncEngine {
  static const String _paidRequestPrefix = 'paid_request:';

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
  TransactionByIdLoader? _getTransactionById;
  TransactionUpdater? _updateTransaction;
  ApprovalsByTransactionLoader? _getApprovalsByTransactionId;
  TransactionSaver? _saveTransaction;
  ApprovalSaver? _saveApproval;
  FriendSaver? _saveFriend;

  Timer? _syncTimer;
  StreamSubscription<List<DeviceEntity>>? _discoverySubscription;
  bool _isSyncing = false;
  bool _isStarted = false;

  final _syncStatusController = StreamController<SyncStatus>.broadcast();
  Stream<SyncStatus> get syncStatus => _syncStatusController.stream;

  SyncEngine({
    required SocketService socketService,
    required DiscoveryService discoveryService,
    required CryptoService cryptoService,
  }) : _socketService = socketService,
       _discoveryService = discoveryService,
       _cryptoService = cryptoService;

  void configure({
    required String userId,
    required String deviceId,
    required String publicKey,
    required String userName,
    required TransactionIdStore getTransactionIds,
    required TransactionsByIdsLoader getTransactionsByIds,
    required TransactionByIdLoader getTransactionById,
    required TransactionUpdater updateTransaction,
    required ApprovalsByTransactionLoader getApprovalsByTransactionId,
    required TransactionSaver saveTransaction,
    required ApprovalSaver saveApproval,
    required FriendSaver saveFriend,
  }) {
    _userId = userId;
    _deviceId = deviceId;
    _publicKey = publicKey;
    _userName = userName;
    _getTransactionIds = getTransactionIds;
    _getTransactionsByIds = getTransactionsByIds;
    _getTransactionById = getTransactionById;
    _updateTransaction = updateTransaction;
    _getApprovalsByTransactionId = getApprovalsByTransactionId;
    _saveTransaction = saveTransaction;
    _saveApproval = saveApproval;
    _saveFriend = saveFriend;
  }

  Future<void> start() async {
    if (_isStarted) {
      appLogger.i('ℹ️ Sync engine already started');
      return;
    }

    appLogger.i('🚀 Starting sync engine...');

    _socketService.setMessageHandler(_handleMessage);

    // Try multiple ports if default is blocked
    bool serverStarted = false;
    int port = AppConstants.defaultPort;

    for (int attempt = 0; attempt < 5 && !serverStarted; attempt++) {
      try {
        await _socketService.startServer(port: port);
        appLogger.i('✅ Socket server started on port $port');
        serverStarted = true;
      } catch (e) {
        appLogger.w('⚠️ Port $port blocked, trying ${port + 1}');
        port++;
      }
    }

    if (!serverStarted) {
      appLogger.e('❌ Could not start server on any port');
      _syncStatusController.add(SyncStatus.error);
    }

    try {
      await _discoveryService.startBroadcast(
        deviceId: _deviceId,
        userId: _userId,
        deviceName: _userName,
        port: port, // Use the actual port that worked
      );
      appLogger.i('✅ mDNS broadcast started for $_userName on port $port');
    } catch (e) {
      appLogger.e('❌ Failed to start mDNS broadcast', error: e);
      appLogger.i(
        '💡 Continuing without mDNS broadcast - direct connections may still work',
      );
    }

    try {
      await _discoveryService.startDiscovery();
      appLogger.i('✅ mDNS discovery started');

      // Listen to discovered devices
      await _discoverySubscription?.cancel();
      _discoverySubscription = _discoveryService.discoveredDevices.listen((devices) {
        appLogger.i(
          '📱 Discovered ${devices.length} devices: ${devices.map((d) => d.name).join(", ")}',
        );
        if (devices.isNotEmpty) {
          _syncStatusController.add(SyncStatus.completed);
        }
      });
    } catch (e) {
      appLogger.e('❌ Failed to start mDNS discovery', error: e);
      appLogger.i(
        '💡 Continuing without mDNS discovery - manual connections may still work',
      );
    }

    // Start periodic sync
    _syncTimer = Timer.periodic(AppConstants.syncInterval, (_) {
      appLogger.d('⏰ Periodic sync triggered');
      _syncWithPeers();
    });

    _isStarted = true;

    appLogger.i('✅ Sync engine started successfully');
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
      case AppConstants.messageTypeFriendLink:
        await _handleFriendLinkMessage(message, client);
        break;
    }
  }

  Future<void> _handleFriendLinkMessage(
    P2PMessage message,
    Socket client,
  ) async {
    try {
      final targetDeviceId =
          message.payload['target_device_id'] as String? ?? '';
      final targetPublicKey =
          message.payload['target_public_key'] as String? ?? '';
      if (targetDeviceId != _deviceId || targetPublicKey != _publicKey) {
        return;
      }

      final senderName = message.payload['sender_name'] as String? ?? '';
      final senderPublicKey =
          message.payload['sender_public_key'] as String? ?? '';
      if (senderName.isEmpty ||
          senderPublicKey.isEmpty ||
          _saveFriend == null) {
        return;
      }

      final friend = FriendEntity(
        id: message.senderId,
        name: senderName,
        publicKey: senderPublicKey,
        deviceId: message.senderDeviceId,
        createdAt: DateTime.now(),
      );

      await _saveFriend!(friend);

      final ack = P2PMessage.ack(
        senderId: _userId,
        senderDeviceId: _deviceId,
        originalMessageType: AppConstants.messageTypeFriendLink,
      );
      await _socketService.sendMessage(client, ack);
      appLogger.i('🤝 Added friend from QR mutual link: $senderName');
    } catch (e) {
      appLogger.e('Failed to process friend link message', error: e);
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

    final theirIds = List<String>.from(
      message.payload['known_transaction_ids'] as List,
    );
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
    final approvals = <Map<String, dynamic>>[];

    if (_getApprovalsByTransactionId != null) {
      for (final txn in transactions) {
        final txnApprovals = await _getApprovalsByTransactionId!(txn.id);
        approvals.addAll(txnApprovals.map((a) => a.toJson()));
      }
    }

    final response = P2PMessage.syncResponse(
      senderId: _userId,
      senderDeviceId: _deviceId,
      transactions: transactions.map((t) => t.toJson()).toList(),
      approvals: approvals,
    );
    await _socketService.sendMessage(client, response);
  }

  Future<void> _handleSyncResponse(P2PMessage message) async {
    if (_saveTransaction == null) return;

    final txnList = message.payload['transactions'] as List;
    final approvalList = message.payload['approvals'] as List? ?? const [];
    int saved = 0;
    final affectedTransactionIds = <String>{};

    for (final txnJson in txnList) {
      try {
        final txn = TransactionEntity.fromJson(txnJson as Map<String, dynamic>);

        // Validate signature before saving
        // In production, look up the payer's public key and verify
        // await _cryptoService.verify(txn.signingPayload, txn.signature, payerPublicKey);
        await _saveTransaction!(txn);
        await _maybeCreatePendingApprovalForMe(txn);
        affectedTransactionIds.add(txn.id);
        saved++;
      } catch (e) {
        appLogger.e('Failed to process synced transaction', error: e);
      }
    }

    if (_saveApproval != null) {
      for (final approvalJson in approvalList) {
        try {
          final approval = ApprovalEntity.fromJson(
            approvalJson as Map<String, dynamic>,
          );
          await _saveApproval!(approval);
          affectedTransactionIds.add(approval.transactionId);
        } catch (e) {
          appLogger.e('Failed to process synced approval', error: e);
        }
      }
    }

    for (final transactionId in affectedTransactionIds) {
      await _reconcileTransactionStatus(transactionId);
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
      await _maybeCreatePendingApprovalForMe(txn);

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

  Future<void> _handleApprovalMessage(P2PMessage message, Socket client) async {
    if (_saveApproval == null) return;

    try {
      final approvalJson = message.payload['approval'] as Map<String, dynamic>;
      final approval = ApprovalEntity.fromJson(approvalJson);
      await _saveApproval!(approval);
      await _reconcileTransactionStatus(approval.transactionId);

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
      appLogger.i('🔄 Syncing with ${devices.length} peers');

      if (devices.isEmpty) {
        appLogger.w('⚠️ No peers discovered for sync');
        _syncStatusController.add(SyncStatus.idle);
        _isSyncing = false;
        return;
      }

      final myIds = await _getTransactionIds!();
      appLogger.d('📊 Local transactions: ${myIds.length}');

      for (final device in devices) {
        if (device.id == _deviceId) continue;

        appLogger.d('🔗 Syncing with ${device.name}');
        final socket = await _socketService.connectToPeer(
          device.host,
          device.port,
        );

        if (socket == null) {
          appLogger.w('⚠️ Could not connect to ${device.name}');
          continue;
        }

        // Send handshake
        final handshake = P2PMessage.handshake(
          senderId: _userId,
          senderDeviceId: _deviceId,
          publicKey: _publicKey,
          name: _userName,
        );
        await _socketService.sendMessage(socket, handshake);
        appLogger.d('🤝 Sent handshake to ${device.name}');

        // Send sync request
        final syncRequest = P2PMessage.syncRequest(
          senderId: _userId,
          senderDeviceId: _deviceId,
          knownTransactionIds: myIds,
          ledgerVersion: myIds.length,
        );
        await _socketService.sendMessage(socket, syncRequest);
        appLogger.d('📤 Sent sync request to ${device.name}');
      }

      _syncStatusController.add(SyncStatus.completed);
    } catch (e) {
      appLogger.e('❌ Sync failed', error: e);
      _syncStatusController.add(SyncStatus.error);
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> propagateTransaction(TransactionEntity transaction) async {
    appLogger.i('📤 Propagating transaction: ${transaction.title}');

    final message = P2PMessage.transaction(
      senderId: _userId,
      senderDeviceId: _deviceId,
      transaction: transaction.toJson(),
    );

    await _socketService.broadcastMessage(message);
    appLogger.d('📡 Broadcasted to connected peers');

    // Also try to send to discovered devices
    final devices = _discoveryService.currentDevices;
    appLogger.i('📱 Sending to ${devices.length} discovered devices');

    for (final device in devices) {
      if (device.id == _deviceId) continue;

      appLogger.d(
        '🔗 Connecting to ${device.name} at ${device.host}:${device.port}',
      );
      final socket = await _socketService.connectToPeer(
        device.host,
        device.port,
      );

      if (socket != null) {
        await _socketService.sendMessage(socket, message);
        appLogger.i('✅ Sent transaction to ${device.name}');
      } else {
        appLogger.w('⚠️ Failed to connect to ${device.name}');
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

    // Also try discovered peers (important on hotspot/local-only setups)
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

  Future<void> propagateFriendLinkRequest({
    required String targetDeviceId,
    required String targetPublicKey,
  }) async {
    if (_userId.isEmpty || _deviceId.isEmpty || _publicKey.isEmpty) return;

    final message = P2PMessage.friendLink(
      senderId: _userId,
      senderDeviceId: _deviceId,
      targetDeviceId: targetDeviceId,
      targetPublicKey: targetPublicKey,
      senderName: _userName,
      senderPublicKey: _publicKey,
    );

    // Send to all discovered peers; only target device will accept.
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

    await _socketService.broadcastMessage(message);
  }

  Future<void> _maybeCreatePendingApprovalForMe(TransactionEntity txn) async {
    if (_saveApproval == null) return;
    if (txn.status != TransactionStatus.pending) return;
    if (txn.payerId == _userId) return;
    if (!txn.participantIds.contains(_userId)) return;

    final now = DateTime.now();
    final approval = ApprovalEntity(
      id: '${txn.id}_$_userId',
      transactionId: txn.id,
      participantId: _userId,
      status: ApprovalStatus.pending,
      createdAt: now,
      updatedAt: now,
      signature: '',
    );

    try {
      await _saveApproval!(approval);
    } catch (e) {
      // Best effort: approval may already exist.
      appLogger.d('Pending approval already exists for txn ${txn.id}: $e');
    }
  }

  Future<void> _reconcileTransactionStatus(String transactionId) async {
    if (_getTransactionById == null ||
        _getApprovalsByTransactionId == null ||
        _updateTransaction == null) {
      return;
    }

    final txn = await _getTransactionById!(transactionId);
    if (txn == null) return;

    final approvals = await _getApprovalsByTransactionId!(transactionId);
    if (approvals.isEmpty) return;

    final debtApprovals = approvals
        .where((a) => !(a.comment?.startsWith(_paidRequestPrefix) ?? false))
        .toList();
    final paidApprovals = approvals
        .where((a) => a.comment?.startsWith(_paidRequestPrefix) ?? false)
        .toList();

    TransactionStatus targetStatus;
    if (debtApprovals.any((a) => a.status == ApprovalStatus.rejected)) {
      targetStatus = TransactionStatus.rejected;
    } else if (debtApprovals.any(
      (a) => a.status == ApprovalStatus.editRequested,
    )) {
      targetStatus = TransactionStatus.editRequested;
    } else if (debtApprovals.isNotEmpty &&
        debtApprovals.every((a) => a.status == ApprovalStatus.approved)) {
      if (paidApprovals.any((a) => a.status == ApprovalStatus.approved)) {
        targetStatus = TransactionStatus.paid;
      } else if (paidApprovals.any((a) => a.status == ApprovalStatus.pending)) {
        targetStatus = TransactionStatus.paymentRequested;
      } else {
        targetStatus = txn.status == TransactionStatus.paid
            ? txn.status
            : TransactionStatus.confirmed;
      }
    } else {
      targetStatus = TransactionStatus.pending;
    }

    if (targetStatus == txn.status) return;

    await _updateTransaction!(
      txn.copyWith(status: targetStatus, version: txn.version + 1),
    );
  }

  Future<void> syncNow() async {
    await _syncWithPeers();
  }

  Future<void> connectToPeerManually(String host, int port) async {
    appLogger.i('🔗 Manual connection to $host:$port');

    try {
      final socket = await _socketService.connectToPeer(host, port);

      if (socket == null) {
        appLogger.e('❌ Failed to connect to $host:$port');
        return;
      }

      // Send handshake
      final handshake = P2PMessage.handshake(
        senderId: _userId,
        senderDeviceId: _deviceId,
        publicKey: _publicKey,
        name: _userName,
      );
      await _socketService.sendMessage(socket, handshake);

      // Trigger sync
      if (_getTransactionIds != null) {
        final myIds = await _getTransactionIds!();
        final syncRequest = P2PMessage.syncRequest(
          senderId: _userId,
          senderDeviceId: _deviceId,
          knownTransactionIds: myIds,
          ledgerVersion: myIds.length,
        );
        await _socketService.sendMessage(socket, syncRequest);
      }

      appLogger.i('✅ Manual connection successful');
      _syncStatusController.add(SyncStatus.completed);
    } catch (e) {
      appLogger.e('❌ Manual connection failed', error: e);
      _syncStatusController.add(SyncStatus.error);
    }
  }

  Future<void> stop() async {
    _syncTimer?.cancel();
    _syncTimer = null;
    await _discoverySubscription?.cancel();
    _discoverySubscription = null;
    await _socketService.stop();
    await _discoveryService.stop();
    _isStarted = false;
    _syncStatusController.add(SyncStatus.idle);
    appLogger.i('Sync engine stopped');
  }

  Future<void> restart() async {
    appLogger.i('🔄 Restarting sync engine...');
    await stop();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await start();
    await syncNow();
  }

  void dispose() {
    _syncStatusController.close();
    stop();
  }
}

enum SyncStatus { idle, syncing, completed, error }
