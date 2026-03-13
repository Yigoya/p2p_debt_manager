import 'package:equatable/equatable.dart';

enum ApprovalStatus { pending, approved, rejected, editRequested }

class ApprovalEntity extends Equatable {
  final String id;
  final String transactionId;
  final String participantId;
  final ApprovalStatus status;
  final String? comment;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String signature;

  const ApprovalEntity({
    required this.id,
    required this.transactionId,
    required this.participantId,
    required this.status,
    this.comment,
    required this.createdAt,
    required this.updatedAt,
    required this.signature,
  });

  ApprovalEntity copyWith({
    String? id,
    String? transactionId,
    String? participantId,
    ApprovalStatus? status,
    String? comment,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? signature,
  }) {
    return ApprovalEntity(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      participantId: participantId ?? this.participantId,
      status: status ?? this.status,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      signature: signature ?? this.signature,
    );
  }

  String get signingPayload =>
      '$id|$transactionId|$participantId|${status.name}|${updatedAt.toIso8601String()}';

  Map<String, dynamic> toJson() => {
    'id': id,
    'transaction_id': transactionId,
    'participant_id': participantId,
    'status': status.name,
    'comment': comment,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'signature': signature,
  };

  factory ApprovalEntity.fromJson(Map<String, dynamic> json) => ApprovalEntity(
    id: json['id'] as String,
    transactionId: json['transaction_id'] as String,
    participantId: json['participant_id'] as String,
    status: ApprovalStatus.values.byName(json['status'] as String),
    comment: json['comment'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
    signature: json['signature'] as String,
  );

  @override
  List<Object?> get props => [
    id, transactionId, participantId, status, comment,
    createdAt, updatedAt, signature,
  ];
}
