import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/constants/app_constants.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/sync/sync_engine.dart';

class NetworkDebugScreen extends ConsumerWidget {
  const NetworkDebugScreen({super.key});

  void _showManualConnectionDialog(BuildContext context, WidgetRef ref) {
    final hostController = TextEditingController();
    final portController = TextEditingController(
      text: AppConstants.defaultPort.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connect Manually'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter the IP address of the other device.\n'
              'You can find it below under "This Device"',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: hostController,
              decoration: const InputDecoration(
                labelText: 'IP Address',
                hintText: '192.168.1.100',
                prefixIcon: Icon(Icons.computer),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: portController,
              decoration: const InputDecoration(
                labelText: 'Port',
                prefixIcon: Icon(Icons.settings_ethernet),
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final host = hostController.text.trim();
              final port =
                  int.tryParse(portController.text) ?? AppConstants.defaultPort;

              if (host.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter an IP address'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              Navigator.pop(context);

              final syncEngine = ref.read(syncEngineProvider);
              await syncEngine.connectToPeerManually(host, port);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Connecting to $host:$port...'),
                  ),
                );
              }
            },
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }

  Future<String> _getLocalIPAddress() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );

      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (addr.address.startsWith('127.')) continue;
          if (addr.address.startsWith('192.168.') ||
              addr.address.startsWith('10.')) {
            return addr.address;
          }
        }
      }

      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (!addr.address.startsWith('127.')) {
            return addr.address;
          }
        }
      }

      return 'No IP found';
    } catch (e) {
      return 'Error: $e';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discoveryService = ref.watch(discoveryServiceProvider);
    final syncEngine = ref.watch(syncEngineProvider);
    final socketService = ref.watch(socketServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Network Debug'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await syncEngine.syncNow();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Manual sync triggered')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Server Status',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        socketService.isRunning
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: socketService.isRunning
                            ? Colors.green
                            : Colors.red,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        socketService.isRunning
                            ? 'Server Running'
                            : 'Server Stopped',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sync Status',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<SyncStatus>(
                    stream: syncEngine.syncStatus,
                    builder: (context, snapshot) {
                      final status = snapshot.data ?? SyncStatus.idle;
                      Color color;
                      IconData icon;

                      switch (status) {
                        case SyncStatus.syncing:
                          color = Colors.blue;
                          icon = Icons.sync;
                          break;
                        case SyncStatus.completed:
                          color = Colors.green;
                          icon = Icons.check_circle;
                          break;
                        case SyncStatus.error:
                          color = Colors.red;
                          icon = Icons.error;
                          break;
                        case SyncStatus.idle:
                          color = Colors.grey;
                          icon = Icons.cloud_off;
                          break;
                      }

                      return Row(
                        children: [
                          Icon(icon, color: color),
                          const SizedBox(width: 8),
                          Text(status.name.toUpperCase()),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This Device',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  FutureBuilder<String>(
                    future: _getLocalIPAddress(),
                    builder: (context, snapshot) {
                      final ip = snapshot.data ?? 'Loading...';
                      return ListTile(
                        leading: const Icon(Icons.phone_android),
                        title: const Text('My IP Address'),
                        subtitle: Text(
                          ip,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.info_outline),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Share This IP'),
                                content: Text(
                                  'Share this IP address with the other device:\n\n$ip\n\nPort: ${AppConstants.defaultPort}',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('OK'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.settings_ethernet),
                    title: const Text('Port'),
                    subtitle: Text(
                      '${AppConstants.defaultPort}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Discovered Devices',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder(
                    stream: discoveryService.discoveredDevices,
                    builder: (context, snapshot) {
                      final devices = snapshot.data ?? [];

                      if (devices.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'No devices discovered yet.\nMake sure both devices are on the same WiFi network.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        );
                      }

                      return Column(
                        children: devices.map((device) {
                          return ListTile(
                            leading: const Icon(Icons.phone_android),
                            title: Text(device.name),
                            subtitle: Text('${device.host}:${device.port}'),
                            trailing: Text(
                              'User: ${device.userId.substring(0, 8)}...',
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () async {
              await syncEngine.syncNow();
            },
            icon: const Icon(Icons.sync),
            label: const Text('Force Sync Now'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _showManualConnectionDialog(context, ref),
            icon: const Icon(Icons.add_link),
            label: const Text('Connect Manually by IP'),
          ),
          const SizedBox(height: 16),
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Text(
                        'Troubleshooting',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Both devices must be on the same WiFi network\n'
                    '• Disable mobile data to ensure WiFi is used\n'
                    '• Some routers block device discovery (use manual connect)\n'
                    '• Check WiFi settings allow local network access\n'
                    '• Try restarting the app on both devices\n'
                    '• If auto-discovery fails, use "Connect Manually by IP"',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
