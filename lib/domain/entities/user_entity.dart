import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String id;
  final String name;
  final String publicKey;
  final String privateKey;
  final String deviceId;
  final DateTime createdAt;

  const UserEntity({
    required this.id,
    required this.name,
    required this.publicKey,
    required this.privateKey,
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

  factory UserEntity.fromJson(Map<String, dynamic> json) => UserEntity(
    id: json['id'] as String,
    name: json['name'] as String,
    publicKey: json['public_key'] as String,
    privateKey: '',
    deviceId: json['device_id'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  @override
  List<Object?> get props => [id, name, publicKey, deviceId, createdAt];
}
