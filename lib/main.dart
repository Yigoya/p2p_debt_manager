import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/core/theme/app_theme.dart';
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

class AppStartup extends ConsumerWidget {
  const AppStartup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          _initSyncEngine(ref);
          return const HomeScreen();
        }

        return const OnboardingScreen();
      },
    );
  }

  void _initSyncEngine(WidgetRef ref) {
    () async {
      final userRepo = ref.read(userRepositoryProvider);
      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;
      if (user == null) return;

      final syncEngine = ref.read(syncEngineProvider);
      final txnRepo = ref.read(transactionRepositoryProvider);
      final approvalRepo = ref.read(approvalRepositoryProvider);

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
        saveTransaction: (txn) async {
          await txnRepo.createTransaction(txn);
        },
        saveApproval: (approval) async {
          await approvalRepo.createApproval(approval);
        },
      );
    }();
  }
}
