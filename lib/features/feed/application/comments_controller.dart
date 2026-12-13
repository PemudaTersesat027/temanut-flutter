import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/comment.dart';
import 'feed_controller.dart';

enum CommentsStatus { loading, ready, error }

class CommentsState {
  const CommentsState({
    this.comments = const [],
    this.status = CommentsStatus.loading,
    this.error,
    this.sending = false,
    this.loadingMore = false,
    this.nextCursor,
    this.hasMore = false,
  });

  final List<PostComment> comments;
  final CommentsStatus status;
  final String? error;
  final bool sending;
  final bool loadingMore;
  final String? nextCursor;
  final bool hasMore;

  CommentsState copyWith({
    List<PostComment>? comments,
    CommentsStatus? status,
    String? error,
    bool clearError = false,
    bool? sending,
    bool? loadingMore,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
  }) {
    return CommentsState(
      comments: comments ?? this.comments,
      status: status ?? this.status,
      error: clearError ? null : (error ?? this.error),
      sending: sending ?? this.sending,
      loadingMore: loadingMore ?? this.loadingMore,
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

final commentsControllerProvider = NotifierProvider.autoDispose
    .family<CommentsController, CommentsState, String>(
  (postId) => CommentsController(postId),
);

class CommentsController extends Notifier<CommentsState> {
  CommentsController(this.postId);

  final String postId;
  int _requestId = 0;

  @override
  CommentsState build() {
    Future.microtask(() {
      if (ref.mounted) _loadInitial();
    });
    return const CommentsState();
  }

  Future<void> retry() => _loadInitial();

  Future<void> _loadInitial() async {
    if (!ref.mounted) return;

    final request = ++_requestId;
    state = state.copyWith(
      status: CommentsStatus.loading,
      clearError: true,
      loadingMore: false,
      clearNextCursor: true,
      hasMore: false,
    );

    try {
      final result = await ref.read(feedRepositoryProvider).getComments(
            postId,
            limit: 30,
          );

      if (!ref.mounted || request != _requestId) return;

      state = state.copyWith(
        status: CommentsStatus.ready,
        comments: result.items,
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        clearError: true,
      );
    } on ApiException catch (error) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: CommentsStatus.error,
        error: error.message,
      );
    } catch (_) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: CommentsStatus.error,
        error: 'Gagal memuat komentar. Coba lagi.',
      );
    }
  }

  Future<String?> loadMore() async {
    if (state.loadingMore || !state.hasMore || state.nextCursor == null) {
      return null;
    }

    state = state.copyWith(loadingMore: true);

    try {
      final result = await ref.read(feedRepositoryProvider).getComments(
            postId,
            cursor: state.nextCursor,
          );

      if (!ref.mounted) return null;

      state = state.copyWith(
        comments: [...state.comments, ...result.items],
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
      return 'Gagal memuat komentar berikutnya.';
    }
  }

  /// Returns `null` on success, or a user-facing error message.
  Future<String?> send(String body) async {
    final text = body.trim();
    if (text.isEmpty || state.sending) return null;

    state = state.copyWith(sending: true, clearError: true);

    try {
      final comment = await ref.read(feedRepositoryProvider).createComment(
            postId: postId,
            body: text,
          );

      if (!ref.mounted) return null;

      state = state.copyWith(
        status: CommentsStatus.ready,
        comments: [...state.comments, comment],
        sending: false,
      );

      ref.read(feedControllerProvider.notifier).noteCommentAdded(postId);
      return null;
    } on ApiException catch (error) {
      if (ref.mounted) state = state.copyWith(sending: false);
      return error.message;
    } catch (_) {
      if (ref.mounted) state = state.copyWith(sending: false);
      return 'Gagal mengirim komentar. Periksa koneksi dan coba lagi.';
    }
  }
}
