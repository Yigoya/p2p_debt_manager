import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/core/utils/id_generator.dart';
import 'package:p2p_debt_manager/features/friends/providers/friends_provider.dart';
import 'package:p2p_debt_manager/features/friends/screens/qr_scanner_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';

class AddFriendScreen extends ConsumerStatefulWidget {
  const AddFriendScreen({super.key});

  @override
  ConsumerState<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends ConsumerState<AddFriendScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _nameController = TextEditingController();
  final _publicKeyController = TextEditingController();
  final _deviceIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _publicKeyController.dispose();
    _deviceIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Friend'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'QR Code', icon: Icon(Icons.qr_code)),
            Tab(text: 'Manual', icon: Icon(Icons.edit)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildQRTab(context), _buildManualTab(context)],
      ),
    );
  }

  Widget _buildQRTab(BuildContext context) {
    return FutureBuilder(
      future: ref.read(userRepositoryProvider).getCurrentUser(),
      builder: (context, snapshot) {
        final user = snapshot.data?.value;
        if (user == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final qrData = jsonEncode({
          'id': user.id,
          'name': user.name,
          'public_key': user.publicKey,
          'device_id': user.deviceId,
        });

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'Share your QR code',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Let your friend scan this to add you',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(26),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 250,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                user.name,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                'Scan a friend\'s QR code',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _scanQRCode,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Scan QR Code'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildManualTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Add friend manually',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'For quick testing, just enter a name',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Friend\'s Name',
              prefixIcon: Icon(Icons.person),
              hintText: 'e.g., Abel, Nahom, Sara',
            ),
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _addFriendManually(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _publicKeyController,
            decoration: const InputDecoration(
              labelText: 'Public Key (optional)',
              prefixIcon: Icon(Icons.key),
              hintText: 'Leave empty for testing',
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _deviceIdController,
            decoration: const InputDecoration(
              labelText: 'Device ID (optional)',
              prefixIcon: Icon(Icons.devices),
              hintText: 'Leave empty for testing',
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _addFriendManually,
            icon: const Icon(Icons.person_add),
            label: const Text('Add Friend'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _scanQRCode() async {
    try {
      final result = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(builder: (_) => const QRScannerScreen()),
      );

      if (result != null && mounted) {
        // Extract friend data from QR code
        final friendUserId = result['id'] as String;
        final name = result['name'] as String;
        final publicKey = result['public_key'] as String;
        final deviceId = result['device_id'] as String;

        // Add the friend
        await ref
            .read(friendsProvider.notifier)
            .addFriend(
              friendId: friendUserId,
              name: name,
              publicKey: publicKey,
              deviceId: deviceId,
            );

        // Ask the scanned device to add us back (mutual friendship)
        final syncEngine = ref.read(syncEngineProvider);
        await syncEngine.propagateFriendLinkRequest(
          targetDeviceId: deviceId,
          targetPublicKey: publicKey,
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$name added. Sending add-back request...'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      _showError('Failed to scan QR code: ${e.toString()}');
    }
  }

  void _addFriendManually() {
    final name = _nameController.text.trim();
    final publicKey = _publicKeyController.text.trim();
    final deviceId = _deviceIdController.text.trim();

    if (name.isEmpty) {
      _showError('Please enter a name');
      return;
    }

    // Generate dummy keys if not provided (for testing purposes)
    final finalPublicKey = publicKey.isNotEmpty
        ? publicKey
        : 'pk_${IdGenerator.generate().substring(0, 8)}';
    final finalDeviceId = deviceId.isNotEmpty
        ? deviceId
        : IdGenerator.generate();

    ref
        .read(friendsProvider.notifier)
        .addFriend(
          name: name,
          publicKey: finalPublicKey,
          deviceId: finalDeviceId,
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name added successfully!'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}
