class AppConstants {
  AppConstants._();

  static const String appName = 'P2P Debt Manager';
  static const String appVersion = '1.0.0';

  // Database
  static const String databaseName = 'p2p_debt_manager.db';
  static const int databaseVersion = 1;

  // Networking
  static const String mdnsServiceType = '_p2pdebt._tcp';
  static const int defaultPort = 42424;
  static const Duration syncInterval = Duration(seconds: 30);
  static const Duration discoveryTimeout = Duration(seconds: 10);
  static const Duration handshakeTimeout = Duration(seconds: 5);

  // Sync
  static const int maxSyncBatchSize = 100;
  static const int maxRetries = 3;

  // Currency
  static const String defaultCurrency = 'ETB';

  // Protocol
  static const String protocolVersion = '1.0';
  static const String messageTypeHandshake = 'handshake';
  static const String messageTypeSyncRequest = 'sync_request';
  static const String messageTypeSyncResponse = 'sync_response';
  static const String messageTypeTransaction = 'transaction';
  static const String messageTypeApproval = 'approval';
  static const String messageTypeFriendLink = 'friend_link';
  static const String messageTypeAck = 'ack';
}
