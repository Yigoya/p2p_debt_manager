import 'package:equatable/equatable.dart';

enum SplitType { equal, custom, percentage }

enum TransactionStatus {
  pending,
  confirmed,
  paymentRequested,
  rejected,
  editRequested,
  paid,
}

class TransactionEntity extends Equatable {
  final String id;
  final String title;
  final String? description;
  final double amount;
  final String currency;
  final String payerId;
  final List<String> participantIds;
  final SplitType splitType;
  final Map<String, double> splitValues;
  final DateTime createdAt;
  final TransactionStatus status;
  final String signature;
  final int version;

  const TransactionEntity({
    required this.id,
    required this.title,
    this.description,
    required this.amount,
    required this.currency,
    required this.payerId,
    required this.participantIds,
    required this.splitType,
    required this.splitValues,
    required this.createdAt,
    required this.status,
    required this.signature,
    this.version = 1,
  });

  TransactionEntity copyWith({
    String? id,
    String? title,
    String? description,
    double? amount,
    String? currency,
    String? payerId,
    List<String>? participantIds,
    SplitType? splitType,
    Map<String, double>? splitValues,
    DateTime? createdAt,
    TransactionStatus? status,
    String? signature,
    int? version,
  }) {
    return TransactionEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      payerId: payerId ?? this.payerId,
      participantIds: participantIds ?? this.participantIds,
      splitType: splitType ?? this.splitType,
      splitValues: splitValues ?? this.splitValues,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      signature: signature ?? this.signature,
      version: version ?? this.version,
    );
  }

  String get signingPayload {
    final sortedParticipants = List<String>.from(participantIds)..sort();
    final sortedSplitKeys = splitValues.keys.toList()..sort();
    final splitStr = sortedSplitKeys
        .map((k) => '$k:${splitValues[k]}')
        .join(',');
    return '$id|$title|$amount|$currency|$payerId|'
        '${sortedParticipants.join(',')}|'
        '${splitType.name}|$splitStr|'
        '${createdAt.toIso8601String()}|$version';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'amount': amount,
    'currency': currency,
    'payer_id': payerId,
    'participant_ids': participantIds,
    'split_type': splitType.name,
    'split_values': splitValues,
    'created_at': createdAt.toIso8601String(),
    'status': status.name,
    'signature': signature,
    'version': version,
  };

  factory TransactionEntity.fromJson(Map<String, dynamic> json) {
    return TransactionEntity(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      payerId: json['payer_id'] as String,
      participantIds: List<String>.from(json['participant_ids'] as List),
      splitType: SplitType.values.byName(json['split_type'] as String),
      splitValues: Map<String, double>.from(
        (json['split_values'] as Map).map(
          (k, v) => MapEntry(k as String, (v as num).toDouble()),
        ),
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
      status: TransactionStatus.values.byName(json['status'] as String),
      signature: json['signature'] as String,
      version: json['version'] as int? ?? 1,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    amount,
    currency,
    payerId,
    participantIds,
    splitType,
    splitValues,
    createdAt,
    status,
    signature,
    version,
  ];
}
