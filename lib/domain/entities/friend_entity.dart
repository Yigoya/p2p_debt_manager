import 'package:equatable/equatable.dart';

class FriendEntity extends Equatable {
  final String id;
  final String name;
  final String publicKey;
  final String deviceId;
  final DateTime createdAt;

  const FriendEntity({
    required this.id,
    required this.name,
    required this.publicKey,
    required this.deviceId,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'public_key': publicKey,
    'device_id': deviceId,
    'created_at': createdAt.toIso8601String(),
  };

  factory FriendEntity.fromJson(Map<String, dynamic> json) => FriendEntity(
    id: json['id'] as String,
    name: json['name'] as String,
    publicKey: json['public_key'] as String,
    deviceId: json['device_id'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  @override
  List<Object?> get props => [id, name, publicKey, deviceId, createdAt];
}
