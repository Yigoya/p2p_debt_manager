import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/theme/app_theme.dart';
import 'package:p2p_debt_manager/core/utils/date_utils.dart';
import 'package:p2p_debt_manager/features/approvals/providers/approvals_provider.dart';

class ApprovalsScreen extends ConsumerWidget {
  const ApprovalsScreen({super.key});

  static const String _paidRequestPrefix = 'paid_request:';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(approvalsProvider);

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.pendingApprovals.isEmpty) {
      return _buildEmptyState(context);
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(approvalsProvider.notifier).loadApprovals(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: state.pendingApprovals.length,
        itemBuilder: (context, index) {
          return _buildApprovalCard(
            context,
            ref,
            state.pendingApprovals[index],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 64,
            color: Theme.of(context).colorScheme.onSurface.withAlpha(102),
          ),
          const SizedBox(height: 16),
          Text(
            'All caught up!',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No pending approvals',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withAlpha(102),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalCard(
    BuildContext context,
    WidgetRef ref,
    ApprovalWithTransaction item,
  ) {
    final txn = item.transaction;
    final isPaidRequest =
        item.approval.comment?.startsWith(_paidRequestPrefix) ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      (isPaidRequest ? Colors.blue : AppTheme.warningColor)
                          .withAlpha(26),
                  child: Icon(
                    isPaidRequest ? Icons.payments : Icons.pending_actions,
                    color: isPaidRequest ? Colors.blue : AppTheme.warningColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isPaidRequest
                            ? 'Confirm payment • ${txn.title}'
                            : txn.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        AppDateUtils.formatRelative(txn.createdAt),
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withAlpha(102),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  AppDateUtils.formatCurrency(txn.amount),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            if (txn.description != null && txn.description!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                txn.description!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              '${txn.participantIds.length} participants | ${txn.splitType.name} split',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurface.withAlpha(102),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showRejectDialog(context, ref, item),
                    icon: const Icon(Icons.close, color: Colors.red),
                    label: Text(
                      isPaidRequest ? 'Reject Paid' : 'Reject',
                      style: TextStyle(color: Colors.red),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
                if (!isPaidRequest) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _showEditRequestDialog(context, ref, item),
                      icon: const Icon(Icons.edit, color: Colors.orange),
                      label: const Text(
                        'Request Edit',
                        style: TextStyle(color: Colors.orange),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.orange),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ref
                          .read(approvalsProvider.notifier)
                          .approveTransaction(item.approval);
                    },
                    icon: const Icon(Icons.check),
                    label: Text(isPaidRequest ? 'Approve Paid' : 'Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showRejectDialog(
    BuildContext context,
    WidgetRef ref,
    ApprovalWithTransaction item,
  ) {
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Transaction'),
        content: TextField(
          controller: commentController,
          decoration: const InputDecoration(labelText: 'Reason (optional)'),
          maxLines: 2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(approvalsProvider.notifier)
                  .rejectTransaction(
                    item.approval,
                    commentController.text.trim().isNotEmpty
                        ? commentController.text.trim()
                        : null,
                  );
              Navigator.pop(context);
            },
            child: const Text('Reject', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showEditRequestDialog(
    BuildContext context,
    WidgetRef ref,
    ApprovalWithTransaction item,
  ) {
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Request Edit'),
        content: TextField(
          controller: commentController,
          decoration: const InputDecoration(labelText: 'What needs to change?'),
          maxLines: 2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final comment = commentController.text.trim();
              if (comment.isNotEmpty) {
                ref
                    .read(approvalsProvider.notifier)
                    .requestEdit(item.approval, comment);
                Navigator.pop(context);
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }
}
