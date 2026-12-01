import 'dart:async';

import 'package:bonsoir/bonsoir.dart';
import 'package:p2p_debt_manager/core/constants/app_constants.dart';
import 'package:p2p_debt_manager/core/utils/logger.dart';
import 'package:p2p_debt_manager/domain/entities/device_entity.dart';

class DiscoveryService {
  BonsoirBroadcast? _broadcast;
  BonsoirDiscovery? _discovery;
  String _selfDeviceId = '';
  final _discoveredDevices = <String, DeviceEntity>{};
  final _deviceStreamController =
      StreamController<List<DeviceEntity>>.broadcast();

  Stream<List<DeviceEntity>> get discoveredDevices =>
      _deviceStreamController.stream;

  List<DeviceEntity> get currentDevices => _discoveredDevices.values.toList();

  Future<void> startBroadcast({
    required String deviceId,
    required String userId,
    required String deviceName,
    required int port,
  }) async {
    try {
      _selfDeviceId = deviceId;

      final service = BonsoirService(
        name: deviceName,
        type: AppConstants.mdnsServiceType,
        port: port,
        attributes: {'device_id': deviceId, 'user_id': userId},
      );

      _broadcast = BonsoirBroadcast(service: service);
      await _broadcast!.ready;
      await _broadcast!.start();
      appLogger.i('mDNS broadcast started: $deviceName on port $port');
    } catch (e) {
      appLogger.e('Failed to start mDNS broadcast', error: e);
    }
  }

  Future<void> startDiscovery() async {
    try {
      _discovery = BonsoirDiscovery(type: AppConstants.mdnsServiceType);
      await _discovery!.ready;
      await _discovery!.start();

      _discovery!.eventStream?.listen((event) {
        if (event.type == BonsoirDiscoveryEventType.discoveryServiceFound) {
          _onServiceFound(event);
        } else if (event.type ==
            BonsoirDiscoveryEventType.discoveryServiceResolved) {
          _onServiceResolved(event);
        } else if (event.type ==
            BonsoirDiscoveryEventType.discoveryServiceLost) {
          _onServiceLost(event);
        }
      });

      appLogger.i('mDNS discovery started');
    } catch (e) {
      appLogger.e('Failed to start mDNS discovery', error: e);
    }
  }

  void _onServiceFound(BonsoirDiscoveryEvent event) {
    final service = event.service;
    if (service == null) return;

    appLogger.d('Service found: ${service.name}');

    if (event.isServiceResolved) {
      _onServiceResolved(event);
      return;
    }

    try {
      final discovery = _discovery;
      if (discovery == null) return;

      // Trigger explicit resolve so we can get host/port.
      service.resolve(discovery.serviceResolver);
    } catch (e) {
      appLogger.w('Failed to resolve discovered service: ${service.name} ($e)');
    }
  }

  void _onServiceResolved(BonsoirDiscoveryEvent event) {
    final service = event.service;
    if (service == null) return;

    final resolvedService = service is ResolvedBonsoirService ? service : null;
    if (resolvedService == null) return;

    final deviceId = resolvedService.attributes['device_id'] ?? '';
    final userId = resolvedService.attributes['user_id'] ?? '';
    final host = resolvedService.host?.trim() ?? '';

    if (deviceId.isEmpty) return;
    if (_selfDeviceId.isNotEmpty && deviceId == _selfDeviceId) return;
    if (host.isEmpty) {
      appLogger.w(
        'Ignoring resolved service without host: ${resolvedService.name}',
      );
      return;
    }

    final device = DeviceEntity(
      id: deviceId,
      userId: userId,
      name: resolvedService.name,
      host: host,
      port: resolvedService.port,
      lastSeen: DateTime.now(),
    );

    _discoveredDevices[deviceId] = device;
    _deviceStreamController.add(_discoveredDevices.values.toList());
    appLogger.i(
      'Service resolved: ${device.name} at ${device.host}:${device.port}',
    );
  }

  void _onServiceLost(BonsoirDiscoveryEvent event) {
    final service = event.service;
    if (service == null) return;

    final deviceId = service.attributes['device_id'] ?? '';
    if (deviceId.isNotEmpty) {
      _discoveredDevices.remove(deviceId);
      _deviceStreamController.add(_discoveredDevices.values.toList());
      appLogger.i('Service lost: ${service.name}');
    }
  }

  Future<void> stop() async {
    await _broadcast?.stop();
    await _discovery?.stop();
    _broadcast = null;
    _discovery = null;
    _discoveredDevices.clear();
    appLogger.i('Discovery service stopped');
  }

  void dispose() {
    _deviceStreamController.close();
    stop();
  }
}
