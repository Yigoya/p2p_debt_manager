import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/constants/app_constants.dart';
import 'package:p2p_debt_manager/core/theme/app_theme.dart';
import 'package:p2p_debt_manager/domain/entities/transaction_entity.dart';
import 'package:p2p_debt_manager/features/friends/providers/friends_provider.dart';
import 'package:p2p_debt_manager/features/friends/screens/add_friend_screen.dart';
import 'package:p2p_debt_manager/features/transactions/providers/transactions_provider.dart';
import 'package:p2p_debt_manager/features/dashboard/providers/dashboard_provider.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final String? preselectedFriendId;

  const AddTransactionScreen({super.key, this.preselectedFriendId});

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _nlpController = TextEditingController();

  SplitType _splitType = SplitType.equal;
  final Set<String> _selectedFriendIds = {};
  String _currency = AppConstants.defaultCurrency;
  bool _showNlpInput = false;

  @override
  void initState() {
    super.initState();
    if (widget.preselectedFriendId != null) {
      _selectedFriendIds.add(widget.preselectedFriendId!);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    _nlpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final friendsState = ref.watch(friendsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Transaction'),
        actions: [
          IconButton(
            icon: Icon(_showNlpInput ? Icons.edit_note : Icons.auto_awesome),
            onPressed: () {
              setState(() => _showNlpInput = !_showNlpInput);
            },
            tooltip: 'Natural language input',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _showNlpInput
            ? _buildNlpInput(context, friendsState)
            : _buildForm(context, friendsState),
      ),
    );
  }

  Widget _buildNlpInput(BuildContext context, FriendsState friendsState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: AppTheme.primaryColor),
                    const SizedBox(width: 8),
                    Text(
                      'Smart Input',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Describe the expense naturally',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withAlpha(153),
                      ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nlpController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText:
                        'e.g., "I paid 600 birr for dinner for me and Abel"',
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => _parseNlpInput(friendsState),
                  child: const Text('Parse & Create'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Examples:',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        _buildExample('I paid 300 birr for lunch with Abel'),
        _buildExample('Spent 150 on coffee for me and Nahom'),
        _buildExample('I paid 600 birr dinner for me and Abel'),
      ],
    );
  }

  Widget _buildExample(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        '  "$text"',
        style: TextStyle(
          fontStyle: FontStyle.italic,
          color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, FriendsState friendsState) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Title',
              prefixIcon: Icon(Icons.title),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Title is required' : null,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _amountController,
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    final amount = double.tryParse(v);
                    if (amount == null || amount <= 0) return 'Invalid amount';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: DropdownButtonFormField<String>(
                  initialValue: _currency,
                  decoration: const InputDecoration(labelText: 'Currency'),
                  items: const [
                    DropdownMenuItem(value: 'ETB', child: Text('ETB')),
                    DropdownMenuItem(value: 'USD', child: Text('USD')),
                    DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                  ],
                  onChanged: (v) => setState(() => _currency = v!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descriptionController,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              prefixIcon: Icon(Icons.notes),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          Text(
            'Split Type',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          SegmentedButton<SplitType>(
            segments: const [
              ButtonSegment(
                value: SplitType.equal,
                label: Text('Equal'),
                icon: Icon(Icons.balance),
              ),
              ButtonSegment(
                value: SplitType.custom,
                label: Text('Custom'),
                icon: Icon(Icons.tune),
              ),
              ButtonSegment(
                value: SplitType.percentage,
                label: Text('%'),
                icon: Icon(Icons.percent),
              ),
            ],
            selected: {_splitType},
            onSelectionChanged: (v) =>
                setState(() => _splitType = v.first),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Participants',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              TextButton.icon(
                onPressed: () => _navigateToAddFriend(context),
                icon: const Icon(Icons.person_add, size: 18),
                label: const Text('Add Friend'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (friendsState.friends.isEmpty)
            Card(
              child: InkWell(
                onTap: () => _navigateToAddFriend(context),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 48,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withAlpha(102),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No friends yet',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap to add friends to split expenses',
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withAlpha(153),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ...friendsState.friends.map((friend) {
              final isSelected = _selectedFriendIds.contains(friend.id);
              return CheckboxListTile(
                title: Text(friend.name),
                value: isSelected,
                onChanged: (v) {
                  setState(() {
                    if (v == true) {
                      _selectedFriendIds.add(friend.id);
                    } else {
                      _selectedFriendIds.remove(friend.id);
                    }
                  });
                },
                secondary: CircleAvatar(
                  backgroundColor: AppTheme.primaryColor.withAlpha(26),
                  child: Text(
                    friend.name[0].toUpperCase(),
                    style: TextStyle(color: AppTheme.primaryColor),
                  ),
                ),
              );
            }),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _createTransaction,
            icon: const Icon(Icons.add),
            label: const Text('Create Transaction'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  void _parseNlpInput(FriendsState friendsState) {
    final input = _nlpController.text.trim();
    if (input.isEmpty) return;

    final parser = ref.read(nlpParserProvider);
    final parsed = parser.parse(input);

    if (!parsed.isValid) {
      _showError('Could not parse the expense. Please try again.');
      return;
    }

    // Match participant names to friends
    final matchedIds = <String>[];
    for (final name in parsed.participantNames) {
      final friend = friendsState.friends.where(
        (f) => f.name.toLowerCase().contains(name.toLowerCase()),
      );
      if (friend.isNotEmpty) {
        matchedIds.add(friend.first.id);
      }
    }

    if (matchedIds.isEmpty && parsed.participantNames.isNotEmpty) {
      _showError(
          'Could not match participants. Please check friend names.');
      return;
    }

    // Fill form and switch to it
    _titleController.text = parsed.title ?? 'Expense';
    _amountController.text = parsed.amount.toString();
    _currency = parsed.currency ?? AppConstants.defaultCurrency;
    _selectedFriendIds.addAll(matchedIds);

    setState(() => _showNlpInput = false);
  }

  void _createTransaction() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedFriendIds.isEmpty) {
      _showError('Please select at least one participant');
      return;
    }

    final amount = double.parse(_amountController.text);

    ref.read(transactionsProvider.notifier).createTransaction(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isNotEmpty
              ? _descriptionController.text.trim()
              : null,
          amount: amount,
          currency: _currency,
          participantIds: _selectedFriendIds.toList(),
          splitType: _splitType,
        );

    // Refresh dashboard
    ref.read(dashboardProvider.notifier).loadDashboard();

    Navigator.pop(context);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _navigateToAddFriend(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddFriendScreen(),
      ),
    );
    // Refresh friends list after returning
    ref.read(friendsProvider.notifier).loadFriends();
  }
}
