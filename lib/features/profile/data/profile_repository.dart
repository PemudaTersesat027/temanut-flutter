import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/domain/app_user.dart';
import '../../feed/domain/paged_result.dart';
import '../../feed/domain/post.dart';

class ProfileRepository {
  const ProfileRepository(this._api);

  final ApiClient _api;

  Future<AppUser> getMe() async {
    final envelope = await _api.get('/api/v1/me');
    return _userFrom(envelope);
  }

  Future<AppUser> getProfile(String username) async {
    final handle = Formatters.withoutAt(username);
    final envelope = await _api.get(
      '/api/v1/users/${Uri.encodeComponent(handle)}/profile',
    );
    return _userFrom(envelope);
  }

  Future<AppUser> updateMe({
    String? fullName,
    String? username,
    String? bio,
    String? studyProgram,
    String? cohort,
    String? location,
    String? avatarAttachmentId,
    String? coverAttachmentId,
  }) async {
    final envelope = await _api.patch(
      '/api/v1/me',
      body: {
        'full_name': ?fullName,
        if (username != null) 'username': Formatters.withoutAt(username),
        'bio': ?bio,
        'study_program': ?studyProgram,
        'cohort': ?cohort,
        'location': ?location,
        'avatar_attachment_id': ?avatarAttachmentId,
        'cover_attachment_id': ?coverAttachmentId,
      },
    );
    return _userFrom(envelope);
  }

  Future<AppUser> uploadAvatar({
    required String filePath,
    required String fileName,
  }) async {
    final attachmentId = await uploadImage(filePath, fileName);
    return updateMe(avatarAttachmentId: attachmentId);
  }

  Future<AppUser> uploadCover({
    required String filePath,
    required String fileName,
  }) async {
    final attachmentId = await uploadImage(filePath, fileName);
    return updateMe(coverAttachmentId: attachmentId);
  }

  Future<String> uploadImage(String filePath, String fileName) async {
    final envelope = await _api.upload(
      '/api/v1/uploads',
      filePath: filePath,
      fileName: fileName,
    );
    final attachment = envelope.dataMap['attachment'];
    final payload = attachment is Map
        ? Map<String, dynamic>.from(attachment)
        : envelope.dataMap;
    final id = payload['id'];
    return id is String ? id : '';
  }

  Future<PagedResult<Post>> getMyPosts({
    String? cursor,
    int limit = 20,
  }) async {
    final envelope = await _api.get(
      '/api/v1/me/posts',
      query: {
        'filter': 'latest',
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

  Future<PagedResult<AppUser>> getConnections(
    String username, {
    required bool followers,
    String? cursor,
    int limit = 20,
  }) async {
    final handle = Formatters.withoutAt(username);
    final envelope = await _api.get(
      '/api/v1/users/${Uri.encodeComponent(handle)}/'
      '${followers ? 'followers' : 'following'}',
      query: {
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    final data = envelope.data;
    dynamic list = data;
    if (data is Map) {
      list = data['users'] ?? data['items'] ?? data['data'];
    }

    return PagedResult.fromEnvelope(list, envelope.meta, AppUser.fromJson);
  }

  AppUser _userFrom(ApiEnvelope envelope) {
    final user = envelope.dataMap['user'];
    final payload = user is Map
        ? Map<String, dynamic>.from(user)
        : envelope.dataMap;
    return AppUser.fromJson(payload);
  }
}
