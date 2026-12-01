import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/core/theme/app_theme.dart';
import 'package:p2p_debt_manager/core/utils/id_generator.dart';
import 'package:p2p_debt_manager/domain/entities/friend_entity.dart';
import 'package:p2p_debt_manager/features/home/home_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameController = TextEditingController();
  bool _isCreating = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(
                Icons.account_balance_wallet_rounded,
                size: 80,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(height: 24),
              Text(
                'P2P Debt Manager',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Track expenses & debts with friends\nNo server required',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                ),
              ),
              const Spacer(),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Your Name',
                  prefixIcon: Icon(Icons.person),
                  hintText: 'Enter your name to get started',
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _createUser(),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isCreating ? null : _createUser,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isCreating
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Get Started', style: TextStyle(fontSize: 16)),
              ),
              const SizedBox(height: 16),
              Text(
                'Your data stays on your device.\nSecured with Ed25519 cryptography.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(102),
                ),
              ),
              const Spacer(flex: 1),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createUser() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final userRepo = ref.read(userRepositoryProvider);
      final result = await userRepo.createUser(name: name);

      if (result.isSuccess && mounted) {
        // Start sync engine after user creation
        final syncEngine = ref.read(syncEngineProvider);
        final user = result.value!;
        syncEngine.configure(
          userId: user.id,
          deviceId: user.deviceId,
          publicKey: user.publicKey,
          userName: user.name,
          getTransactionIds: () async {
            final txnRepo = ref.read(transactionRepositoryProvider);
            final ids = await txnRepo.getAllTransactionIds();
            return ids.value ?? [];
          },
          getTransactionsByIds: (ids) async {
            final txnRepo = ref.read(transactionRepositoryProvider);
            final txns = await txnRepo.getTransactionsByIds(ids);
            return txns.value ?? [];
          },
          getTransactionById: (id) async {
            final txnRepo = ref.read(transactionRepositoryProvider);
            final txn = await txnRepo.getTransactionById(id);
            return txn.value;
          },
          updateTransaction: (txn) async {
            final txnRepo = ref.read(transactionRepositoryProvider);
            await txnRepo.updateTransaction(txn);
          },
          getApprovalsByTransactionId: (transactionId) async {
            final approvalRepo = ref.read(approvalRepositoryProvider);
            final approvals = await approvalRepo.getApprovalsByTransactionId(
              transactionId,
            );
            return approvals.value ?? [];
          },
          saveTransaction: (txn) async {
            final txnRepo = ref.read(transactionRepositoryProvider);
            final existing = await txnRepo.getTransactionById(txn.id);
            if (existing.value != null) {
              await txnRepo.updateTransaction(txn);
            } else {
              await txnRepo.createTransaction(txn);
            }
          },
          saveApproval: (approval) async {
            final approvalRepo = ref.read(approvalRepositoryProvider);
            final existingByTxn = await approvalRepo
                .getApprovalsByTransactionId(approval.transactionId);
            final existing = (existingByTxn.value ?? const []).any(
              (a) => a.id == approval.id,
            );

            if (existing) {
              await approvalRepo.updateApproval(approval);
            } else {
              await approvalRepo.createApproval(approval);
            }
          },
          saveFriend: (friend) async {
            final friendRepo = ref.read(friendRepositoryProvider);
            final existing = await friendRepo.getFriendByPublicKey(
              friend.publicKey,
            );
            if (existing.value != null) {
              return;
            }

            final toSave = FriendEntity(
              id: friend.id.isNotEmpty ? friend.id : IdGenerator.generate(),
              name: friend.name,
              publicKey: friend.publicKey,
              deviceId: friend.deviceId,
              createdAt: DateTime.now(),
            );
            await friendRepo.addFriend(toSave);
          },
        );

        // Important: start networking immediately after first user creation.
        // Without this, peer discovery/link messages won't work until app restart.
        await syncEngine.start();

        if (!mounted) return;

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }
}
