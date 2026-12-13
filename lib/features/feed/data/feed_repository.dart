import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../domain/comment.dart';
import '../domain/group_member.dart';
import '../domain/group_summary.dart';
import '../domain/paged_result.dart';
import '../domain/post.dart';
import '../domain/suggested_account.dart';

enum FeedFilter {
  forYou('Untuk Kamu', 'for_you'),
  latest('Terbaru', 'latest'),
  following('Mengikuti', 'following'),
  groups('Grup Saya', 'groups');

  const FeedFilter(this.label, this.apiValue);

  final String label;
  final String apiValue;
}

class FeedRepository {
  const FeedRepository(this._api);

  final ApiClient _api;

  Future<PagedResult<Post>> getFeed({
    required FeedFilter filter,
    String? cursor,
    int limit = 20,
  }) async {
    final envelope = await _api.get(
      '/api/v1/feed',
      query: {
        'filter': filter.apiValue,
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      Post.fromJson,
    );
  }

  Future<PagedResult<PostComment>> getComments(
    String postId, {
    String? cursor,
    int limit = 20,
  }) async {
    final envelope = await _api.get(
      '/api/v1/posts/${Uri.encodeComponent(postId)}/comments',
      query: {
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      PostComment.fromJson,
    );
  }

  Future<PostComment> createComment({
    required String postId,
    required String body,
  }) async {
    final envelope = await _api.post(
      '/api/v1/posts/${Uri.encodeComponent(postId)}/comments',
      body: {'body': body},
    );

    final comment = envelope.dataMap['comment'];
    final payload = comment is Map
        ? Map<String, dynamic>.from(comment)
        : envelope.dataMap;

    return PostComment.fromJson(payload);
  }

  Future<Map<String, dynamic>> toggleLike({
    required String postId,
    required bool liked,
  }) async {
    final path = '/api/v1/posts/${Uri.encodeComponent(postId)}/like';
    final envelope =
        liked ? await _api.put(path) : await _api.delete(path);
    return envelope.dataMap;
  }

  Future<Map<String, dynamic>> toggleBookmark({
    required String postId,
    required bool saved,
  }) async {
    final path = '/api/v1/posts/${Uri.encodeComponent(postId)}/bookmark';
    final envelope =
        saved ? await _api.put(path) : await _api.delete(path);
    return envelope.dataMap;
  }

  Future<String> sharePost(String postId) async {
    final envelope = await _api.post(
      '/api/v1/posts/${Uri.encodeComponent(postId)}/share',
      body: {'target': 'copy_link'},
    );

    final data = envelope.dataMap;
    final shareUrl = data['share_url'];
    if (shareUrl is String && shareUrl.isNotEmpty) {
      return shareUrl;
    }

    return '${AppConfig.resolvedApiBaseUrl}/post/$postId';
  }

  Future<PagedResult<SuggestedAccount>> getSuggestions({
    int limit = 20,
    String? cursor,
  }) async {
    final envelope = await _api.get(
      '/api/v1/users/suggestions',
      query: {
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      SuggestedAccount.fromJson,
    );
  }

  Future<PagedResult<GroupSummary>> getGroups({
    String scope = 'discover',
    String? category,
    String? query,
    String? cursor,
    int limit = 20,
  }) async {
    final envelope = await _api.get(
      '/api/v1/groups',
      query: {
        'scope': scope,
        'limit': '$limit',
        if (category != null && category.isNotEmpty) 'category': category,
        if (query != null && query.trim().isNotEmpty) 'query': query.trim(),
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      GroupSummary.fromJson,
    );
  }

  Future<PostAttachment> uploadAttachment({
    required String filePath,
    required String fileName,
  }) async {
    final envelope = await _api.upload(
      '/api/v1/uploads',
      filePath: filePath,
      fileName: fileName,
    );

    final attachment = envelope.dataMap['attachment'];
    final payload = attachment is Map
        ? Map<String, dynamic>.from(attachment)
        : envelope.dataMap;

    return PostAttachment.fromJson(payload);
  }

  Future<Post> createPost({
    required String body,
    required String kind,
    required String category,
    required String visibility,
    String? groupId,
    List<String> attachmentIds = const [],
    String? pollQuestion,
    List<String>? pollOptions,
  }) async {
    final envelope = await _api.post(
      '/api/v1/posts',
      body: {
        'body': body,
        'kind': kind,
        'category': category,
        'visibility': visibility,
        if (groupId != null && groupId.isNotEmpty) 'group_id': groupId,
        if (attachmentIds.isNotEmpty) 'attachment_ids': attachmentIds,
        if (kind == 'poll' && pollQuestion != null)
          'poll': {
            'question': pollQuestion,
            'options': pollOptions ?? const [],
          },
      },
    );

    final post = envelope.dataMap['post'];
    final payload = post is Map
        ? Map<String, dynamic>.from(post)
        : envelope.dataMap;

    return Post.fromJson(payload);
  }

  Future<Post> updatePost(
    String postId, {
    String? body,
    String? category,
    String? visibility,
  }) async {
    final envelope = await _api.patch(
      '/api/v1/posts/${Uri.encodeComponent(postId)}',
      body: {
        'body': ?body,
        'category': ?category,
        'visibility': ?visibility,
      },
    );

    final post = envelope.dataMap['post'];
    final payload = post is Map
        ? Map<String, dynamic>.from(post)
        : envelope.dataMap;

    return Post.fromJson(payload);
  }

  Future<void> deletePost(String postId) async {
    await _api.delete('/api/v1/posts/${Uri.encodeComponent(postId)}');
  }

  Future<PostPoll> votePoll({
    required String postId,
    required String optionId,
  }) async {
    final envelope = await _api.put(
      '/api/v1/posts/${Uri.encodeComponent(postId)}/poll-vote',
      body: {'option_id': optionId},
    );

    final poll = envelope.dataMap['poll'];
    final payload = poll is Map
        ? Map<String, dynamic>.from(poll)
        : envelope.dataMap;

    return PostPoll.fromJson(payload);
  }

  Future<GroupSummary> createGroup({
    required String name,
    required String category,
    required String privacy,
    String? description,
  }) async {
    final envelope = await _api.post(
      '/api/v1/groups',
      body: {
        'name': name,
        'category': category,
        'privacy': privacy,
        if (description != null && description.isNotEmpty)
          'description': description,
      },
    );

    final group = envelope.dataMap['group'];
    final payload = group is Map
        ? Map<String, dynamic>.from(group)
        : envelope.dataMap;

    return GroupSummary.fromJson(payload);
  }

  Future<GroupSummary> getGroup(String groupId) async {
    final envelope = await _api.get(
      '/api/v1/groups/${Uri.encodeComponent(groupId)}',
    );

    final group = envelope.dataMap['group'];
    final payload = group is Map
        ? Map<String, dynamic>.from(group)
        : envelope.dataMap;

    return GroupSummary.fromJson(payload);
  }

  Future<PagedResult<Post>> getGroupPosts(
    String groupId, {
    String? cursor,
    int limit = 20,
  }) async {
    final envelope = await _api.get(
      '/api/v1/groups/${Uri.encodeComponent(groupId)}/posts',
      query: {
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      Post.fromJson,
    );
  }

  Future<List<GroupMember>> getGroupMembers(
    String groupId, {
    int limit = 50,
  }) async {
    final envelope = await _api.get(
      '/api/v1/groups/${Uri.encodeComponent(groupId)}/members',
      query: {'limit': '$limit'},
    );

    final data = envelope.data;
    if (data is! List) return const [];

    return data
        .whereType<Map>()
        .map((item) => GroupMember.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Map<String, dynamic>> joinGroup(String groupId) async {
    final envelope = await _api.put(
      '/api/v1/groups/${Uri.encodeComponent(groupId)}/membership',
    );
    return envelope.dataMap;
  }

  Future<Map<String, dynamic>> leaveGroup(String groupId) async {
    final envelope = await _api.delete(
      '/api/v1/groups/${Uri.encodeComponent(groupId)}/membership',
    );
    return envelope.dataMap;
  }

  Future<Map<String, dynamic>> toggleFollow({
    required String userId,
    required bool following,
  }) async {
    final path = '/api/v1/users/${Uri.encodeComponent(userId)}/follow';
    final envelope =
        following ? await _api.put(path) : await _api.delete(path);
    return envelope.dataMap;
  }
}
