import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:p2p_debt_manager/core/providers/app_providers.dart';
import 'package:p2p_debt_manager/core/utils/id_generator.dart';
import 'package:p2p_debt_manager/domain/entities/friend_entity.dart';

class FriendsState {
  final List<FriendEntity> friends;
  final Map<String, double> balances;
  final bool isLoading;
  final String? error;

  const FriendsState({
    this.friends = const [],
    this.balances = const {},
    this.isLoading = true,
    this.error,
  });

  FriendsState copyWith({
    List<FriendEntity>? friends,
    Map<String, double>? balances,
    bool? isLoading,
    String? error,
  }) {
    return FriendsState(
      friends: friends ?? this.friends,
      balances: balances ?? this.balances,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class FriendsNotifier extends StateNotifier<FriendsState> {
  final Ref _ref;

  FriendsNotifier(this._ref) : super(const FriendsState()) {
    loadFriends();
  }

  Future<void> loadFriends() async {
    state = state.copyWith(isLoading: true);

    try {
      final friendRepo = _ref.read(friendRepositoryProvider);
      final txnRepo = _ref.read(transactionRepositoryProvider);
      final userRepo = _ref.read(userRepositoryProvider);
      final ledger = _ref.read(ledgerEngineProvider);

      final friendsResult = await friendRepo.getAllFriends();
      final friends = friendsResult.value ?? [];

      final userResult = await userRepo.getCurrentUser();
      final user = userResult.value;

      final balances = <String, double>{};

      if (user != null) {
        final txnResult = await txnRepo.getAllTransactions();
        final transactions = txnResult.value ?? [];

        for (final friend in friends) {
          final balance = ledger.calculateBalanceBetween(
            transactions,
            user.id,
            friend.id,
          );
          balances[friend.id] = balance;
        }
      }

      state = state.copyWith(
        friends: friends,
        balances: balances,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> addFriend({
    required String name,
    required String publicKey,
    required String deviceId,
    String? friendId,
  }) async {
    try {
      final friendRepo = _ref.read(friendRepositoryProvider);

      final existing = await friendRepo.getFriendByPublicKey(publicKey);
      if (existing.value != null) {
        await loadFriends();
        return;
      }

      final friend = FriendEntity(
        id: friendId ?? IdGenerator.generate(),
        name: name,
        publicKey: publicKey,
        deviceId: deviceId,
        createdAt: DateTime.now(),
      );

      await friendRepo.addFriend(friend);
      await loadFriends();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> removeFriend(String id) async {
    try {
      final friendRepo = _ref.read(friendRepositoryProvider);
      await friendRepo.removeFriend(id);
      await loadFriends();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final friendsProvider =
    StateNotifierProvider<FriendsNotifier, FriendsState>((ref) {
  return FriendsNotifier(ref);
});
