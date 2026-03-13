import 'package:equatable/equatable.dart';

class DeviceEntity extends Equatable {
  final String id;
  final String userId;
  final String name;
  final String host;
  final int port;
  final DateTime lastSeen;

  const DeviceEntity({
    required this.id,
    required this.userId,
    required this.name,
    required this.host,
    required this.port,
    required this.lastSeen,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'host': host,
    'port': port,
    'last_seen': lastSeen.toIso8601String(),
  };

  factory DeviceEntity.fromJson(Map<String, dynamic> json) => DeviceEntity(
    id: json['id'] as String,
    userId: json['user_id'] as String,
    name: json['name'] as String,
    host: json['host'] as String,
    port: json['port'] as int,
    lastSeen: DateTime.parse(json['last_seen'] as String),
  );

  @override
  List<Object?> get props => [id, userId, name, host, port, lastSeen];
}
