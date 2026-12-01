import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/core/theme/app_theme.dart';
import 'package:p2p_debt_manager/core/utils/date_utils.dart';
import 'package:p2p_debt_manager/domain/entities/device_entity.dart';
import 'package:p2p_debt_manager/domain/entities/friend_entity.dart';
import 'package:p2p_debt_manager/features/add_transaction/screens/add_transaction_screen.dart';
import 'package:p2p_debt_manager/features/friends/providers/friends_provider.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

class FriendsScreen extends ConsumerWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(friendsProvider);
    final discoveryService = ref.watch(discoveryServiceProvider);

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(friendsProvider.notifier).loadFriends(),
      child: StreamBuilder<List<DeviceEntity>>(
        stream: discoveryService.discoveredDevices,
        initialData: discoveryService.currentDevices,
        builder: (context, snapshot) {
          final networkDevices = snapshot.data ?? const <DeviceEntity>[];

          if (state.friends.isEmpty && networkDevices.isEmpty) {
            return _buildEmptyState(context);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSectionHeader(context, 'Phones in Network'),
              const SizedBox(height: 8),
              if (networkDevices.isEmpty)
                _buildHintCard(context, 'No phones discovered right now')
              else
                ...networkDevices.map(
                  (device) => _buildNetworkDeviceCard(
                    context,
                    state.friends,
                    device,
                  ),
                ),
              const SizedBox(height: 18),
              _buildSectionHeader(context, 'Previously Connected Profiles'),
              const SizedBox(height: 8),
              if (state.friends.isEmpty)
                _buildHintCard(context, 'No profiles yet')
              else
                ...state.friends.map((friend) {
                  final balance = state.balances[friend.id] ?? 0;
                  return _buildFriendCard(context, ref, friend, balance);
                }),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }

  Widget _buildHintCard(BuildContext context, String text) {
    return Card(
      child: ListTile(
        leading: Icon(
          Icons.info_outline,
          color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
        ),
        title: Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
          ),
        ),
      ),
    );
  }

  Widget _buildNetworkDeviceCard(
    BuildContext context,
    List<FriendEntity> friends,
    DeviceEntity device,
  ) {
    FriendEntity? matchedFriend;
    for (final friend in friends) {
      if (friend.deviceId == device.id) {
        matchedFriend = friend;
        break;
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () {
          if (matchedFriend == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Add this phone as friend first to create transaction'),
              ),
            );
            return;
          }
          _openAddTransaction(context, preselectedFriendId: matchedFriend.id);
        },
        leading: const CircleAvatar(
          backgroundColor: Color(0x1A4CAF50),
          child: Icon(Icons.smartphone, color: Colors.green),
        ),
        title: Text(
          device.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          matchedFriend == null
              ? '${device.host}:${device.port}'
              : '${device.host}:${device.port} • ${matchedFriend.name}',
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 64,
            color: Theme.of(context).colorScheme.onSurface.withAlpha(102),
          ),
          const SizedBox(height: 16),
          Text(
            'No friends yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add friends to start splitting expenses',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withAlpha(102),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendCard(
    BuildContext context,
    WidgetRef ref,
    FriendEntity friend,
    double balance,
  ) {
    final isOwed = balance > 0;
    final balanceColor = balance == 0
        ? Colors.grey
        : (isOwed ? AppTheme.successColor : AppTheme.errorColor);
    final balanceText = balance == 0
        ? 'Settled up'
        : isOwed
        ? 'owes you ${AppDateUtils.formatCurrency(balance.abs())}'
        : 'you owe ${AppDateUtils.formatCurrency(balance.abs())}';

    return Slidable(
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            onPressed: (_) {
              ref.read(friendsProvider.notifier).removeFriend(friend.id);
            },
            backgroundColor: AppTheme.errorColor,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Remove',
            borderRadius: BorderRadius.circular(12),
          ),
        ],
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          onTap: () =>
              _openAddTransaction(context, preselectedFriendId: friend.id),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: CircleAvatar(
            backgroundColor: AppTheme.primaryColor.withAlpha(26),
            child: Text(
              friend.name.isNotEmpty ? friend.name[0].toUpperCase() : '?',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
          title: Text(
            friend.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(balanceText, style: TextStyle(color: balanceColor)),
          trailing: Icon(
            Icons.chevron_right,
            color: Theme.of(context).colorScheme.onSurface.withAlpha(102),
          ),
        ),
      ),
    );
  }

  void _openAddTransaction(
    BuildContext context, {
    required String preselectedFriendId,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AddTransactionScreen(preselectedFriendId: preselectedFriendId),
      ),
    );
  }
}
