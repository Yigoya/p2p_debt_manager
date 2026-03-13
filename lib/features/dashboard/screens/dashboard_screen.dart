import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/theme/app_theme.dart';
import 'package:p2p_debt_manager/core/utils/date_utils.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';
import 'package:p2p_debt_manager/features/dashboard/providers/dashboard_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(dashboardProvider.notifier).loadDashboard(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildBalanceSummary(context, state),
          const SizedBox(height: 24),
          _buildSectionHeader(context, 'Recent Transactions'),
          const SizedBox(height: 12),
          if (state.recentTransactions.isEmpty)
            _buildEmptyState(context)
          else
            ...state.recentTransactions
                .map((txn) => _buildTransactionCard(context, txn, state)),
        ],
      ),
    );
  }

  Widget _buildBalanceSummary(BuildContext context, DashboardState state) {
    return Row(
      children: [
        Expanded(
          child: _buildBalanceCard(
            context,
            title: 'Owed to you',
            amount: state.totalOwedToMe,
            color: AppTheme.successColor,
            icon: Icons.arrow_downward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildBalanceCard(
            context,
            title: 'You owe',
            amount: state.totalIOwe,
            color: AppTheme.errorColor,
            icon: Icons.arrow_upward_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceCard(
    BuildContext context, {
    required String title,
    required double amount,
    required Color color,
    required IconData icon,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withAlpha(153),
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              AppDateUtils.formatCurrency(amount),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_rounded,
              size: 48,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withAlpha(102),
            ),
            const SizedBox(height: 16),
            Text(
              'No transactions yet',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withAlpha(153),
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first transaction to get started',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withAlpha(102),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    TransactionEntity txn,
    DashboardState state,
  ) {
    final isPayer = txn.payerId == state.currentUser?.id;
    final statusColor = switch (txn.status) {
      TransactionStatus.pending => AppTheme.warningColor,
      TransactionStatus.confirmed => AppTheme.successColor,
      TransactionStatus.rejected => AppTheme.errorColor,
      TransactionStatus.editRequested => Colors.orange,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: isPayer
              ? AppTheme.successColor.withAlpha(26)
              : AppTheme.errorColor.withAlpha(26),
          child: Icon(
            isPayer ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
            color: isPayer ? AppTheme.successColor : AppTheme.errorColor,
          ),
        ),
        title: Text(
          txn.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppDateUtils.formatRelative(txn.createdAt)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withAlpha(26),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                txn.status.name.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
        trailing: Text(
          AppDateUtils.formatCurrency(txn.amount),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isPayer ? AppTheme.successColor : AppTheme.errorColor,
          ),
        ),
      ),
    );
  }
}
