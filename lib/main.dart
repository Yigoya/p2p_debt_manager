import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/core/theme/app_theme.dart';
import 'package:p2p_debt_manager/core/utils/id_generator.dart';
import 'package:p2p_debt_manager/domain/entities/friend_entity.dart';
import 'package:p2p_debt_manager/features/home/home_screen.dart';
import 'package:p2p_debt_manager/features/onboarding/screens/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: P2PDebtManagerApp()));
}

class P2PDebtManagerApp extends ConsumerWidget {
  const P2PDebtManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'P2P Debt Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const AppStartup(),
    );
  }
}

class AppStartup extends ConsumerStatefulWidget {
  const AppStartup({super.key});

  @override
  ConsumerState<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends ConsumerState<AppStartup> {
  bool _syncInitialized = false;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: ref.read(userRepositoryProvider).hasUser(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final hasUser = snapshot.data?.value ?? false;

        if (hasUser) {
          if (!_syncInitialized) {
            _syncInitialized = true;
            _initSyncEngine();
          }
          return const HomeScreen();
        }

        return const OnboardingScreen();
      },
    );
  }

  Future<void> _initSyncEngine() async {
    try {
      final userRepo = ref.read(userRepositoryProvider);
      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;
      if (user == null) {
        debugPrint('❌ No user found for sync initialization');
        return;
      }

      debugPrint('🔧 Configuring sync engine for user: ${user.name}');

      final syncEngine = ref.read(syncEngineProvider);
      final txnRepo = ref.read(transactionRepositoryProvider);
      final approvalRepo = ref.read(approvalRepositoryProvider);
      final friendRepo = ref.read(friendRepositoryProvider);

      syncEngine.configure(
        userId: user.id,
        deviceId: user.deviceId,
        publicKey: user.publicKey,
        userName: user.name,
        getTransactionIds: () async {
          final ids = await txnRepo.getAllTransactionIds();
          return ids.value ?? [];
        },
        getTransactionsByIds: (ids) async {
          final txns = await txnRepo.getTransactionsByIds(ids);
          return txns.value ?? [];
        },
        getTransactionById: (id) async {
          final txn = await txnRepo.getTransactionById(id);
          return txn.value;
        },
        updateTransaction: (txn) async {
          await txnRepo.updateTransaction(txn);
        },
        getApprovalsByTransactionId: (transactionId) async {
          final approvals = await approvalRepo.getApprovalsByTransactionId(
            transactionId,
          );
          return approvals.value ?? [];
        },
        saveTransaction: (txn) async {
          final existing = await txnRepo.getTransactionById(txn.id);
          if (existing.value != null) {
            await txnRepo.updateTransaction(txn);
          } else {
            await txnRepo.createTransaction(txn);
          }
        },
        saveApproval: (approval) async {
          final existingByTxn = await approvalRepo.getApprovalsByTransactionId(
            approval.transactionId,
          );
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

      debugPrint('🚀 Starting sync engine...');
      await syncEngine.start();
      debugPrint('✅ Sync engine started successfully');
    } catch (e) {
      debugPrint('❌ Failed to initialize sync engine: $e');
    }
  }
}
