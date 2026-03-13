import 'package:equatable/equatable.dart';

class SyncStateEntity extends Equatable {
  final String deviceId;
  final int ledgerVersion;
  final DateTime lastSyncTimestamp;
  final List<String> knownTransactionIds;

  const SyncStateEntity({
    required this.deviceId,
    required this.ledgerVersion,
    required this.lastSyncTimestamp,
    required this.knownTransactionIds,
  });

  SyncStateEntity copyWith({
    String? deviceId,
    int? ledgerVersion,
    DateTime? lastSyncTimestamp,
    List<String>? knownTransactionIds,
  }) {
    return SyncStateEntity(
      deviceId: deviceId ?? this.deviceId,
      ledgerVersion: ledgerVersion ?? this.ledgerVersion,
      lastSyncTimestamp: lastSyncTimestamp ?? this.lastSyncTimestamp,
      knownTransactionIds: knownTransactionIds ?? this.knownTransactionIds,
    );
  }

  Map<String, dynamic> toJson() => {
    'device_id': deviceId,
    'ledger_version': ledgerVersion,
    'last_sync_timestamp': lastSyncTimestamp.toIso8601String(),
    'known_transaction_ids': knownTransactionIds,
  };

  factory SyncStateEntity.fromJson(Map<String, dynamic> json) =>
      SyncStateEntity(
        deviceId: json['device_id'] as String,
        ledgerVersion: json['ledger_version'] as int,
        lastSyncTimestamp:
            DateTime.parse(json['last_sync_timestamp'] as String),
        knownTransactionIds:
            List<String>.from(json['known_transaction_ids'] as List),
      );

  @override
  List<Object?> get props =>
      [deviceId, ledgerVersion, lastSyncTimestamp, knownTransactionIds];
}
