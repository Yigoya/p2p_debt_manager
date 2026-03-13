import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/core/utils/id_generator.dart';
import 'package:p2p_debt_manager/features/friends/providers/friends_provider.dart';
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
        children: [
          _buildQRTab(context),
          _buildManualTab(context),
        ],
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
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withAlpha(153),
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
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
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
                onPressed: () => _scanQRCode(context),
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
          const SizedBox(height: 24),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Friend\'s Name',
              prefixIcon: Icon(Icons.person),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _publicKeyController,
            decoration: const InputDecoration(
              labelText: 'Public Key',
              prefixIcon: Icon(Icons.key),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _deviceIdController,
            decoration: const InputDecoration(
              labelText: 'Device ID',
              prefixIcon: Icon(Icons.devices),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _addFriendManually,
            child: const Text('Add Friend'),
          ),
        ],
      ),
    );
  }

  Future<void> _scanQRCode(BuildContext context) async {
    // In production, this would open the camera to scan a QR code
    // For now, show a dialog explaining this needs camera access
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('QR Scanner'),
        content: const Text(
          'QR scanning requires camera access. '
          'On a real device, the camera would open to scan your friend\'s QR code.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _addFriendManually() {
    final name = _nameController.text.trim();
    final publicKey = _publicKeyController.text.trim();
    final deviceId = _deviceIdController.text.trim();

    if (name.isEmpty) {
      _showError('Please enter a name');
      return;
    }

    if (publicKey.isEmpty) {
      _showError('Please enter a public key');
      return;
    }

    ref.read(friendsProvider.notifier).addFriend(
          name: name,
          publicKey: publicKey,
          deviceId: deviceId.isNotEmpty ? deviceId : IdGenerator.generate(),
        );

    Navigator.pop(context);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}
