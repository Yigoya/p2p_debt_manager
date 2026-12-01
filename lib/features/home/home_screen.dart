import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/features/add_transaction/screens/add_transaction_screen.dart';
import 'package:p2p_debt_manager/features/approvals/screens/approvals_screen.dart';
import 'package:p2p_debt_manager/features/dashboard/screens/dashboard_screen.dart';
import 'package:p2p_debt_manager/features/friends/screens/add_friend_screen.dart';
import 'package:p2p_debt_manager/features/friends/screens/friends_screen.dart';
import 'package:p2p_debt_manager/features/settings/screens/settings_screen.dart';
import 'package:p2p_debt_manager/features/transactions/screens/transactions_screen.dart';
import 'package:p2p_debt_manager/sync/sync_engine.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  final _screens = const [
    DashboardScreen(),
    FriendsScreen(),
    TransactionsScreen(),
    ApprovalsScreen(),
  ];

  final _titles = const ['Dashboard', 'Friends', 'Transactions', 'Approvals'];

  @override
  Widget build(BuildContext context) {
    final syncEngine = ref.watch(syncEngineProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        actions: [
          // Sync status indicator
          StreamBuilder<SyncStatus>(
            stream: syncEngine.syncStatus,
            builder: (context, snapshot) {
              final status = snapshot.data ?? SyncStatus.idle;
              IconData icon;
              Color color;
              
              switch (status) {
                case SyncStatus.syncing:
                  icon = Icons.sync;
                  color = Colors.blue;
                  break;
                case SyncStatus.completed:
                  icon = Icons.check_circle;
                  color = Colors.green;
                  break;
                case SyncStatus.error:
                  icon = Icons.error;
                  color = Colors.red;
                  break;
                case SyncStatus.idle:
                  icon = Icons.cloud_off;
                  color = Colors.grey;
                  break;
              }
              
              return IconButton(
                icon: Icon(icon, color: color),
                tooltip: 'Sync: ${status.name} (tap: sync, long-press: restart)',
                onPressed: () async {
                  await syncEngine.syncNow();
                },
                onLongPress: () async {
                  await syncEngine.restart();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Sync restarted'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Add Expense',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
              );
            },
          ),
          if (_currentIndex == 1)
            IconButton(
              icon: const Icon(Icons.person_add),
              tooltip: 'Add Friend',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddFriendScreen()),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedFontSize: 12,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_rounded),
            label: 'Friends',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_rounded),
            label: 'Transactions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.approval_rounded),
            label: 'Approvals',
          ),
        ],
      ),
    );
  }
}
