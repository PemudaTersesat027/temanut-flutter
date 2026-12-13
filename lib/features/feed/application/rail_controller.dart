import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/group_summary.dart';
import '../domain/suggested_account.dart';

class RailState {
  const RailState({
    this.suggestions = const [],
    this.groups = const [],
    this.loadingSuggestions = true,
    this.loadingGroups = true,
    this.suggestionsError,
    this.groupsError,
    this.following = const {},
    this.joined = const {},
    this.pendingFollow = const {},
    this.pendingJoin = const {},
  });

  final List<SuggestedAccount> suggestions;
  final List<GroupSummary> groups;
  final bool loadingSuggestions;
  final bool loadingGroups;
  final String? suggestionsError;
  final String? groupsError;

  /// Explicit viewer decisions keyed by id. A stored `false` (unfollow or
  /// leave) has to beat the server payload, so a map beats a set here.
  final Map<String, bool> following;
  final Map<String, bool> joined;
  final Set<String> pendingFollow;
  final Set<String> pendingJoin;

  bool isFollowing(SuggestedAccount account) =>
      following[account.user.id] ?? account.user.isFollowing;

  bool isJoined(GroupSummary group) => joined[group.id] ?? group.isMember;

  RailState copyWith({
    List<SuggestedAccount>? suggestions,
    List<GroupSummary>? groups,
    bool? loadingSuggestions,
    bool? loadingGroups,
    String? suggestionsError,
    bool clearSuggestionsError = false,
    String? groupsError,
    bool clearGroupsError = false,
    Map<String, bool>? following,
    Map<String, bool>? joined,
    Set<String>? pendingFollow,
    Set<String>? pendingJoin,
  }) {
    return RailState(
      suggestions: suggestions ?? this.suggestions,
      groups: groups ?? this.groups,
      loadingSuggestions: loadingSuggestions ?? this.loadingSuggestions,
      loadingGroups: loadingGroups ?? this.loadingGroups,
      suggestionsError:
          clearSuggestionsError ? null : (suggestionsError ?? this.suggestionsError),
      groupsError: clearGroupsError ? null : (groupsError ?? this.groupsError),
      following: following ?? this.following,
      joined: joined ?? this.joined,
      pendingFollow: pendingFollow ?? this.pendingFollow,
      pendingJoin: pendingJoin ?? this.pendingJoin,
    );
  }
}

final railControllerProvider =
    NotifierProvider.autoDispose<RailController, RailState>(RailController.new);

class RailController extends Notifier<RailState> {
  @override
  RailState build() {
    Future.microtask(() {
      if (!ref.mounted) return;
      loadSuggestions();
      loadGroups();
    });
    return const RailState();
  }

  Future<void> loadSuggestions() async {
    if (!ref.mounted) return;

    state = state.copyWith(loadingSuggestions: true, clearSuggestionsError: true);

    try {
      final result = await ref.read(feedRepositoryProvider).getSuggestions(
            limit: 5,
          );
      if (!ref.mounted) return;
      state = state.copyWith(
        suggestions: result.items,
        loadingSuggestions: false,
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        loadingSuggestions: false,
        suggestionsError: error.message,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        loadingSuggestions: false,
        suggestionsError: 'Gagal memuat rekomendasi akun.',
      );
    }
  }

  Future<void> loadGroups() async {
    if (!ref.mounted) return;

    state = state.copyWith(loadingGroups: true, clearGroupsError: true);

    try {
      final result = await ref.read(feedRepositoryProvider).getGroups(
            scope: 'discover',
            limit: 6,
          );
      if (!ref.mounted) return;
      state = state.copyWith(groups: result.items, loadingGroups: false);
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        loadingGroups: false,
        groupsError: error.message,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        loadingGroups: false,
        groupsError: 'Gagal memuat rekomendasi grup.',
      );
    }
  }

  /// Returns `null` on success, or a user-facing error message.
  Future<String?> toggleFollow(SuggestedAccount account) async {
    final userId = account.user.id;
    if (userId.isEmpty) return 'Akun ini belum bisa diikuti.';
    if (state.pendingFollow.contains(userId)) return null;

    final wasFollowing = state.isFollowing(account);
    final target = !wasFollowing;

    state = state.copyWith(
      following: {...state.following, userId: target},
      pendingFollow: {...state.pendingFollow, userId},
    );

    try {
      await ref.read(feedRepositoryProvider).toggleFollow(
            userId: userId,
            following: target,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(
        pendingFollow: {...state.pendingFollow}..remove(userId),
      );
      return null;
    } catch (error) {
      if (!ref.mounted) return null;

      final reverted = {...state.following};
      reverted[userId] = wasFollowing;

      state = state.copyWith(
        following: reverted,
        pendingFollow: {...state.pendingFollow}..remove(userId),
      );

      if (error is ApiException) return error.message;
      return 'Gagal memperbarui status mengikuti.';
    }
  }

  /// Returns `null` on success, or a user-facing error message.
  Future<String?> toggleJoin(GroupSummary group) async {
    if (group.id.isEmpty) return 'Grup ini belum bisa diikuti.';
    if (state.pendingJoin.contains(group.id)) return null;

    final wasJoined = state.isJoined(group);
    final target = !wasJoined;

    state = state.copyWith(
      joined: {...state.joined, group.id: target},
      pendingJoin: {...state.pendingJoin, group.id},
    );

    try {
      if (target) {
        await ref.read(feedRepositoryProvider).joinGroup(group.id);
      } else {
        await ref.read(feedRepositoryProvider).leaveGroup(group.id);
      }

      if (!ref.mounted) return null;

      state = state.copyWith(
        groups: target
            ? state.groups.where((item) => item.id != group.id).toList()
            : state.groups,
        pendingJoin: {...state.pendingJoin}..remove(group.id),
      );
      return null;
    } catch (error) {
      if (!ref.mounted) return null;

      final reverted = {...state.joined};
      reverted[group.id] = wasJoined;

      state = state.copyWith(
        joined: reverted,
        pendingJoin: {...state.pendingJoin}..remove(group.id),
      );

      if (error is ApiException) return error.message;
      return 'Gagal memperbarui keanggotaan grup.';
    }
  }
}
