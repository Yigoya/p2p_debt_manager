import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/theme/app_theme.dart';
import 'package:p2p_debt_manager/core/utils/date_utils.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';
import 'package:p2p_debt_manager/features/approvals/providers/approvals_provider.dart';
import 'package:p2p_debt_manager/features/transactions/providers/transactions_provider.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transactionsProvider);

    return Column(
      children: [
        _buildFilterChips(context, ref, state.filter),
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.transactions.isEmpty
              ? _buildEmptyState(context)
              : RefreshIndicator(
                  onRefresh: () => ref
                      .read(transactionsProvider.notifier)
                      .loadTransactions(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.transactions.length,
                    itemBuilder: (context, index) {
                      return _buildTransactionCard(
                        context,
                        ref,
                        state.currentUserId,
                        state.transactions[index],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChips(
    BuildContext context,
    WidgetRef ref,
    TransactionFilter currentFilter,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: TransactionFilter.values.map((filter) {
          final isSelected = filter == currentFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(filter.name.toUpperCase()),
              selected: isSelected,
              onSelected: (_) {
                ref.read(transactionsProvider.notifier).setFilter(filter);
              },
              selectedColor: AppTheme.primaryColor.withAlpha(26),
              checkmarkColor: AppTheme.primaryColor,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 64,
            color: Theme.of(context).colorScheme.onSurface.withAlpha(102),
          ),
          const SizedBox(height: 16),
          Text(
            'No transactions found',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    WidgetRef ref,
    String? currentUserId,
    TransactionEntity txn,
  ) {
    final statusColor = switch (txn.status) {
      TransactionStatus.pending => AppTheme.warningColor,
      TransactionStatus.confirmed => AppTheme.successColor,
      TransactionStatus.paymentRequested => Colors.blue,
      TransactionStatus.rejected => AppTheme.errorColor,
      TransactionStatus.editRequested => Colors.orange,
      TransactionStatus.paid => Colors.teal,
    };

    final isPayer = currentUserId != null && txn.payerId == currentUserId;
    final isParticipant =
        currentUserId != null && txn.participantIds.contains(currentUserId);

    String debtDirection = 'Not your debt';
    Color debtDirectionColor = Colors.grey;
    if (isPayer) {
      debtDirection = 'Others owe you';
      debtDirectionColor = AppTheme.successColor;
    } else if (isParticipant) {
      debtDirection = 'You owe';
      debtDirectionColor = AppTheme.errorColor;
    }

    final canRequestPaid =
        currentUserId != null &&
        txn.status == TransactionStatus.confirmed &&
        txn.payerId != currentUserId &&
        txn.participantIds.contains(currentUserId);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    txn.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  AppDateUtils.formatCurrency(txn.amount),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            if (txn.description != null && txn.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                txn.description!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(26),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    txn.status.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withAlpha(13),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    txn.splitType.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withAlpha(153),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  AppDateUtils.formatDate(txn.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withAlpha(102),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${txn.participantIds.length} participants',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurface.withAlpha(102),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: debtDirectionColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  debtDirection,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: debtDirectionColor,
                  ),
                ),
              ),
            ),
            if (txn.status == TransactionStatus.pending &&
                isParticipant &&
                !isPayer) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await ref
                        .read(approvalsProvider.notifier)
                        .approveByTransactionId(txn.id);
                    await ref
                        .read(transactionsProvider.notifier)
                        .loadTransactions();
                  },
                  icon: const Icon(Icons.approval),
                  label: const Text('Approve Debt'),
                ),
              ),
            ],
            if (txn.status == TransactionStatus.pending && isPayer) ...[
              const SizedBox(height: 6),
              Text(
                'Waiting for others to approve',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                ),
              ),
            ],
            if (txn.status == TransactionStatus.paymentRequested) ...[
              const SizedBox(height: 10),
              Text(
                'Paid confirmation requested',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue,
                ),
              ),
            ],
            if (canRequestPaid) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () {
                    ref
                        .read(transactionsProvider.notifier)
                        .requestPaidConfirmation(txn);
                  },
                  icon: const Icon(Icons.paid),
                  label: const Text('I Paid • Request Confirm'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
