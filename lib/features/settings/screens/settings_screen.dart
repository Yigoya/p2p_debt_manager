import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/core/theme/app_theme.dart';
import 'package:p2p_debt_manager/features/settings/screens/network_debug_screen.dart';
import 'package:p2p_debt_manager/sync/sync_engine.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: FutureBuilder(
        future: ref.read(userRepositoryProvider).getCurrentUser(),
        builder: (context, snapshot) {
          final user = snapshot.data?.value;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (user != null) ...[
                _buildProfileSection(context, user.name, user.publicKey),
                const SizedBox(height: 24),
              ],
              _buildSyncSection(context, ref),
              const SizedBox(height: 24),
              _buildAboutSection(context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProfileSection(
      BuildContext context, String name, String publicKey) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profile',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppTheme.primaryColor.withAlpha(26),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Key: ${publicKey.substring(0, 20)}...',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withAlpha(102),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncSection(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sync',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.sync),
              title: const Text('Sync Now'),
              subtitle: const Text('Manually trigger peer sync'),
              onTap: () {
                ref.read(syncEngineProvider).syncNow();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sync initiated...')),
                );
              },
            ),
            StreamBuilder<SyncStatus>(
              stream: ref.read(syncEngineProvider).syncStatus,
              builder: (context, snapshot) {
                final status = snapshot.data ?? SyncStatus.idle;
                return ListTile(
                  leading: Icon(
                    status == SyncStatus.syncing
                        ? Icons.sync
                        : Icons.sync_disabled,
                    color: status == SyncStatus.syncing
                        ? AppTheme.primaryColor
                        : null,
                  ),
                  title: Text('Status: ${status.name}'),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.devices),
              title: const Text('Discovered Devices'),
              subtitle: Text(
                '${ref.read(discoveryServiceProvider).currentDevices.length} devices',
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.bug_report),
              title: const Text('Network Debug'),
              subtitle: const Text('View detailed network status'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NetworkDebugScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'About',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('P2P Debt Manager'),
              subtitle: Text('Version 1.0.0'),
            ),
            const ListTile(
              leading: Icon(Icons.security),
              title: Text('Security'),
              subtitle: Text('Ed25519 signed transactions'),
            ),
            const ListTile(
              leading: Icon(Icons.wifi_off),
              title: Text('Offline First'),
              subtitle: Text('Works without internet'),
            ),
          ],
        ),
      ),
    );
  }
}
