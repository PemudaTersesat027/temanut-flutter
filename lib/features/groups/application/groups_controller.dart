import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../feed/domain/group_member.dart';
import '../../feed/domain/group_summary.dart';
import '../../feed/domain/post.dart';

const groupCategories = [
  'Semua',
  'Program studi',
  'Mata kuliah',
  'Angkatan',
  'Minat',
  'Umum',
];

String? groupCategoryCode(String label) {
  return switch (label) {
    'Program studi' => 'study_program',
    'Mata kuliah' => 'course',
    'Angkatan' => 'cohort',
    'Minat' => 'interest',
    'Umum' => 'general',
    _ => null,
  };
}

enum GroupsStatus { loading, ready, error }

class GroupsState {
  const GroupsState({
    required this.scope,
    required this.category,
    required this.groups,
    required this.status,
    this.error,
    this.nextCursor,
    this.hasMore = false,
    this.loadingMore = false,
  });

  factory GroupsState.initial() {
    return const GroupsState(
      scope: 'discover',
      category: 'Semua',
      groups: [],
      status: GroupsStatus.loading,
    );
  }

  /// `joined` or `discover`.
  final String scope;
  final String category;
  final List<GroupSummary> groups;
  final GroupsStatus status;
  final String? error;
  final String? nextCursor;
  final bool hasMore;
  final bool loadingMore;

  bool get isJoined => scope == 'joined';

  GroupsState copyWith({
    String? scope,
    String? category,
    List<GroupSummary>? groups,
    GroupsStatus? status,
    String? error,
    bool clearError = false,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    bool? loadingMore,
  }) {
    return GroupsState(
      scope: scope ?? this.scope,
      category: category ?? this.category,
      groups: groups ?? this.groups,
      status: status ?? this.status,
      error: clearError ? null : (error ?? this.error),
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

final groupsControllerProvider =
    NotifierProvider.autoDispose<GroupsController, GroupsState>(
  GroupsController.new,
);

class GroupsController extends Notifier<GroupsState> {
  int _requestId = 0;
  final Set<String> _pendingMembership = {};

  @override
  GroupsState build() {
    Future.microtask(() {
      if (ref.mounted) _load(reset: true);
    });
    return GroupsState.initial();
  }

  Future<void> setScope(String scope) async {
    if (scope == state.scope) return;
    state = state.copyWith(scope: scope);
    await _load(reset: true);
  }

  Future<void> setCategory(String category) async {
    if (category == state.category) return;
    state = state.copyWith(category: category);
    await _load(reset: true);
  }

  Future<void> search(String query) => _load(reset: true, query: query);

  Future<void> refresh() => _load(reset: true);

  Future<void> retry() => _load(reset: true);

  Future<void> _load({required bool reset, String? query}) async {
    if (!ref.mounted) return;

    final request = ++_requestId;

    if (reset) {
      state = state.copyWith(
        status: GroupsStatus.loading,
        groups: const [],
        clearError: true,
        clearNextCursor: true,
        hasMore: false,
        loadingMore: false,
      );
    } else {
      if (state.loadingMore || !state.hasMore || state.nextCursor == null) {
        return;
      }
      state = state.copyWith(loadingMore: true, clearError: true);
    }

    try {
      final result = await ref.read(feedRepositoryProvider).getGroups(
            scope: state.scope,
            category: groupCategoryCode(state.category),
            query: query,
            cursor: reset ? null : state.nextCursor,
          );
      if (!ref.mounted || request != _requestId) return;

      state = state.copyWith(
        status: GroupsStatus.ready,
        groups: reset ? result.items : [...state.groups, ...result.items],
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        loadingMore: false,
        clearError: true,
      );
    } on ApiException catch (error) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: reset ? GroupsStatus.error : state.status,
        error: error.message,
        loadingMore: false,
      );
    } catch (_) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: reset ? GroupsStatus.error : state.status,
        error: 'Gagal memuat grup. Periksa koneksi dan coba lagi.',
        loadingMore: false,
      );
    }
  }

  Future<String?> loadMore() async {
    if (state.loadingMore || !state.hasMore || state.nextCursor == null) {
      return null;
    }

    final request = ++_requestId;
    state = state.copyWith(loadingMore: true, clearError: true);

    try {
      final result = await ref.read(feedRepositoryProvider).getGroups(
            scope: state.scope,
            category: groupCategoryCode(state.category),
            cursor: state.nextCursor,
          );
      if (!ref.mounted || request != _requestId) return null;

      state = state.copyWith(
        status: GroupsStatus.ready,
        groups: [...state.groups, ...result.items],
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        loadingMore: false,
      );
      return null;
    } on ApiException catch (error) {
      if (!ref.mounted || request != _requestId) return null;
      state = state.copyWith(loadingMore: false);
      return error.message;
    } catch (_) {
      if (!ref.mounted || request != _requestId) return null;
      state = state.copyWith(loadingMore: false);
      return 'Gagal memuat grup berikutnya.';
    }
  }

  Future<void> toggleMembership(GroupSummary group) async {
    if (_pendingMembership.contains(group.id)) return;
    _pendingMembership.add(group.id);

    final joining = !group.isMember;

    _replaceGroup(
      group.copyWith(
        isMember: joining,
        memberCount:
            group.memberCount + (joining ? 1 : -1) < 0 ? 0 : group.memberCount + (joining ? 1 : -1),
        role: joining ? 'member' : '',
      ),
    );

    try {
      final repository = ref.read(feedRepositoryProvider);
      if (joining) {
        await repository.joinGroup(group.id);
      } else {
        await repository.leaveGroup(group.id);
      }

      if (!ref.mounted) return;
      if (!joining && state.isJoined) {
        state = state.copyWith(
          groups:
              state.groups.where((item) => item.id != group.id).toList(),
        );
      }
    } catch (_) {
      if (ref.mounted) _replaceGroup(group);
      rethrow;
    } finally {
      _pendingMembership.remove(group.id);
    }
  }

  void _replaceGroup(GroupSummary group) {
    final index = state.groups.indexWhere((item) => item.id == group.id);
    if (index == -1) return;
    final groups = [...state.groups];
    groups[index] = group;
    state = state.copyWith(groups: groups);
  }

  void addGroup(GroupSummary group) {
    state = state.copyWith(groups: [group, ...state.groups]);
  }
}

enum GroupDetailStatus { loading, ready, error }

class GroupDetailState {
  const GroupDetailState({
    required this.status,
    this.group,
    this.posts = const [],
    this.members = const [],
    this.error,
    this.nextCursor,
    this.hasMore = false,
    this.loadingMore = false,
  });

  factory GroupDetailState.initial() {
    return const GroupDetailState(status: GroupDetailStatus.loading);
  }

  final GroupDetailStatus status;
  final GroupSummary? group;
  final List<Post> posts;
  final List<GroupMember> members;
  final String? error;
  final String? nextCursor;
  final bool hasMore;
  final bool loadingMore;

  bool get isMember => group?.isMember ?? false;

  GroupDetailState copyWith({
    GroupDetailStatus? status,
    GroupSummary? group,
    List<Post>? posts,
    List<GroupMember>? members,
    String? error,
    bool clearError = false,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    bool? loadingMore,
  }) {
    return GroupDetailState(
      status: status ?? this.status,
      group: group ?? this.group,
      posts: posts ?? this.posts,
      members: members ?? this.members,
      error: clearError ? null : (error ?? this.error),
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

final groupDetailControllerProvider = NotifierProvider.autoDispose
    .family<GroupDetailController, GroupDetailState, String>(
  GroupDetailController.new,
);

class GroupDetailController extends Notifier<GroupDetailState> {
  GroupDetailController(this.groupId);

  final String groupId;
  bool _busy = false;

  @override
  GroupDetailState build() {
    Future.microtask(() {
      if (ref.mounted) _load();
    });
    return GroupDetailState.initial();
  }

  Future<void> refresh() => _load();

  Future<void> retry() => _load();

  Future<void> _load() async {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: GroupDetailStatus.loading,
      clearError: true,
      posts: const [],
      members: const [],
      clearNextCursor: true,
      hasMore: false,
    );

    try {
      final repository = ref.read(feedRepositoryProvider);
      final group = await repository.getGroup(groupId);
      final posts = await repository.getGroupPosts(groupId);
      final members = await repository.getGroupMembers(groupId);
      if (!ref.mounted) return;

      state = state.copyWith(
        status: GroupDetailStatus.ready,
        group: group,
        posts: posts.items,
        members: members,
        nextCursor: posts.nextCursor,
        clearNextCursor: posts.nextCursor == null,
        hasMore: posts.hasMore,
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: GroupDetailStatus.error,
        error: error.message,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: GroupDetailStatus.error,
        error: 'Gagal memuat grup. Periksa koneksi dan coba lagi.',
      );
    }
  }

  Future<String?> loadMorePosts() async {
    if (state.loadingMore || !state.hasMore || state.nextCursor == null) {
      return null;
    }

    state = state.copyWith(loadingMore: true);
    try {
      final result = await ref
          .read(feedRepositoryProvider)
          .getGroupPosts(groupId, cursor: state.nextCursor);
      if (!ref.mounted) return null;
      state = state.copyWith(
        posts: [...state.posts, ...result.items],
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        loadingMore: false,
      );
      return null;
    } on ApiException catch (error) {
      if (!ref.mounted) return null;
      state = state.copyWith(loadingMore: false);
      return error.message;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(loadingMore: false);
      return 'Gagal memuat postingan grup.';
    }
  }

  Future<void> toggleMembership() async {
    final group = state.group;
    if (group == null || _busy) return;
    _busy = true;

    final joining = !group.isMember;
    final optimistic = group.copyWith(
      isMember: joining,
      memberCount:
          group.memberCount + (joining ? 1 : -1) < 0 ? 0 : group.memberCount + (joining ? 1 : -1),
      role: joining ? 'member' : '',
    );
    state = state.copyWith(group: optimistic);

    try {
      final repository = ref.read(feedRepositoryProvider);
      if (joining) {
        await repository.joinGroup(group.id);
      } else {
        await repository.leaveGroup(group.id);
      }
    } catch (_) {
      if (ref.mounted) state = state.copyWith(group: group);
      rethrow;
    } finally {
      _busy = false;
    }
  }

  void addPost(Post post) {
    state = state.copyWith(posts: [post, ...state.posts]);
  }

  void replacePost(Post updated) {
    state = state.copyWith(
      posts: [
        for (final item in state.posts)
          item.id == updated.id ? updated : item,
      ],
    );
  }

  void removePost(String postId) {
    state = state.copyWith(
      posts: state.posts.where((item) => item.id != postId).toList(),
    );
  }
}
