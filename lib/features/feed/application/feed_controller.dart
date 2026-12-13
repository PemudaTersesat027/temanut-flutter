import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../data/feed_repository.dart';
import '../domain/post.dart';

enum FeedStatus { loading, ready, error }

class PostCounts {
  const PostCounts({
    required this.likes,
    required this.comments,
    required this.shares,
  });

  final int likes;
  final int comments;
  final int shares;

  PostCounts copyWith({int? likes, int? comments, int? shares}) {
    return PostCounts(
      likes: likes ?? this.likes,
      comments: comments ?? this.comments,
      shares: shares ?? this.shares,
    );
  }
}

class FeedState {
  const FeedState({
    required this.filter,
    required this.posts,
    required this.status,
    required this.likedPosts,
    required this.savedPosts,
    required this.counts,
    this.error,
    this.nextCursor,
    this.hasMore = false,
    this.loadingMore = false,
  });

  factory FeedState.initial() {
    return const FeedState(
      filter: FeedFilter.forYou,
      posts: [],
      status: FeedStatus.loading,
      likedPosts: {},
      savedPosts: {},
      counts: {},
    );
  }

  final FeedFilter filter;
  final List<Post> posts;
  final FeedStatus status;
  final Map<String, bool> likedPosts;
  final Map<String, bool> savedPosts;
  final Map<String, PostCounts> counts;
  final String? error;
  final String? nextCursor;
  final bool hasMore;
  final bool loadingMore;

  bool isLiked(Post post) => likedPosts[post.id] ?? post.viewerHasLiked;
  bool isSaved(Post post) => savedPosts[post.id] ?? post.viewerHasSaved;

  PostCounts countsFor(Post post) =>
      counts[post.id] ??
      PostCounts(
        likes: post.likes,
        comments: post.comments,
        shares: post.shares,
      );

  FeedState copyWith({
    FeedFilter? filter,
    List<Post>? posts,
    FeedStatus? status,
    Map<String, bool>? likedPosts,
    Map<String, bool>? savedPosts,
    Map<String, PostCounts>? counts,
    String? error,
    bool clearError = false,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    bool? loadingMore,
  }) {
    return FeedState(
      filter: filter ?? this.filter,
      posts: posts ?? this.posts,
      status: status ?? this.status,
      likedPosts: likedPosts ?? this.likedPosts,
      savedPosts: savedPosts ?? this.savedPosts,
      counts: counts ?? this.counts,
      error: clearError ? null : (error ?? this.error),
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

final feedControllerProvider =
    NotifierProvider.autoDispose<FeedController, FeedState>(
  FeedController.new,
);

class FeedController extends Notifier<FeedState> {
  int _requestId = 0;
  final Set<String> _pendingLikes = {};
  final Set<String> _pendingSaves = {};

  @override
  FeedState build() {
    Future.microtask(() {
      if (ref.mounted) _load(reset: true);
    });
    return FeedState.initial();
  }

  Future<void> selectFilter(FeedFilter filter) async {
    if (filter == state.filter) return;
    state = state.copyWith(filter: filter);
    await _load(reset: true);
  }

  Future<void> refresh() => _load(reset: true);

  Future<void> retry() => _load(reset: true);

  Future<void> _load({required bool reset}) async {
    if (!ref.mounted) return;

    final request = ++_requestId;
    final filter = state.filter;

    if (reset) {
      state = state.copyWith(
        status: FeedStatus.loading,
        posts: const [],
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
      final result = await ref.read(feedRepositoryProvider).getFeed(
            filter: filter,
            cursor: reset ? null : state.nextCursor,
          );

      if (!ref.mounted || request != _requestId) return;

      state = state.copyWith(
        status: FeedStatus.ready,
        posts: reset ? result.items : [...state.posts, ...result.items],
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        loadingMore: false,
        clearError: true,
      );
    } on ApiException catch (error) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: reset ? FeedStatus.error : state.status,
        error: error.message,
        loadingMore: false,
      );
    } catch (_) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: reset ? FeedStatus.error : state.status,
        error: 'Gagal memuat feed. Periksa koneksi dan coba lagi.',
        loadingMore: false,
      );
    }
  }

  /// Returns `null` when more posts were appended, or an error message.
  Future<String?> loadMore() async {
    if (state.loadingMore || !state.hasMore || state.nextCursor == null) {
      return null;
    }

    final request = ++_requestId;
    state = state.copyWith(loadingMore: true, clearError: true);

    try {
      final result = await ref.read(feedRepositoryProvider).getFeed(
            filter: state.filter,
            cursor: state.nextCursor,
          );

      if (!ref.mounted || request != _requestId) return null;

      state = state.copyWith(
        status: FeedStatus.ready,
        posts: [...state.posts, ...result.items],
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
      return 'Gagal memuat postingan berikutnya.';
    }
  }

  Future<void> toggleLike(Post post) async {
    if (_pendingLikes.contains(post.id)) return;

    final previousLiked = state.isLiked(post);
    final previousCount = state.countsFor(post).likes;
    final target = !previousLiked;

    _pendingLikes.add(post.id);
    _applyLike(post.id, target, previousCount + (target ? 1 : -1));

    try {
      final data = await ref.read(feedRepositoryProvider).toggleLike(
            postId: post.id,
            liked: target,
          );
      if (!ref.mounted) return;

      final viewer = data['viewer_has_liked'];
      final likes = data['likes_count'];
      _applyLike(
        post.id,
        viewer is bool ? viewer : target,
        likes is num ? likes.toInt() : previousCount + (target ? 1 : -1),
      );
    } catch (_) {
      if (ref.mounted) {
        _applyLike(post.id, previousLiked, previousCount);
      }
      rethrow;
    } finally {
      _pendingLikes.remove(post.id);
    }
  }

  Future<void> toggleSave(Post post) async {
    if (_pendingSaves.contains(post.id)) return;

    final previousSaved = state.isSaved(post);
    final target = !previousSaved;

    _pendingSaves.add(post.id);
    state = state.copyWith(
      savedPosts: {...state.savedPosts, post.id: target},
    );

    try {
      final data = await ref.read(feedRepositoryProvider).toggleBookmark(
            postId: post.id,
            saved: target,
          );
      if (!ref.mounted) return;

      final viewer = data['viewer_has_saved'];
      state = state.copyWith(
        savedPosts: {
          ...state.savedPosts,
          post.id: viewer is bool ? viewer : target,
        },
      );
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          savedPosts: {...state.savedPosts, post.id: previousSaved},
        );
      }
      rethrow;
    } finally {
      _pendingSaves.remove(post.id);
    }
  }

  Future<String> share(Post post) {
    return ref.read(feedRepositoryProvider).sharePost(post.id);
  }

  void noteCommentAdded(String postId) {
    final index = state.posts.indexWhere((item) => item.id == postId);
    if (index == -1) return;

    final current = state.countsFor(state.posts[index]);
    state = state.copyWith(
      counts: {
        ...state.counts,
        postId: current.copyWith(comments: current.comments + 1),
      },
    );
  }

  void replacePost(Post updated) {
    final index = state.posts.indexWhere((item) => item.id == updated.id);
    if (index == -1) return;

    final posts = [...state.posts];
    posts[index] = updated;
    state = state.copyWith(posts: posts);
  }

  void removePost(String postId) {
    final posts = state.posts.where((item) => item.id != postId).toList();
    state = state.copyWith(posts: posts);
  }

  void prependPost(Post post) {
    if (state.posts.any((item) => item.id == post.id)) return;
    state = state.copyWith(posts: [post, ...state.posts]);
  }

  void _applyLike(String postId, bool liked, int count) {
    final index = state.posts.indexWhere((item) => item.id == postId);
    final current = index == -1
        ? const PostCounts(likes: 0, comments: 0, shares: 0)
        : state.countsFor(state.posts[index]);

    state = state.copyWith(
      likedPosts: {...state.likedPosts, postId: liked},
      counts: {
        ...state.counts,
        postId: current.copyWith(likes: count < 0 ? 0 : count),
      },
    );
  }
}
