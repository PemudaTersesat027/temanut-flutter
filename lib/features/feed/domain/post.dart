import '../../../core/utils/formatters.dart';
import '../../auth/domain/app_user.dart';

class PostAttachment {
  const PostAttachment({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.url,
    required this.thumbnailUrl,
  });

  final String id;
  final String name;
  final String mimeType;
  final String url;
  final String thumbnailUrl;

  bool get isImage => mimeType.startsWith('image/');

  factory PostAttachment.fromJson(Map<String, dynamic> json) {
    return PostAttachment(
      id: _string(json['id']),
      name: _string(json['name']),
      mimeType: _string(json['mime_type']),
      url: _string(json['url']),
      thumbnailUrl: _string(json['thumbnail_url']),
    );
  }

  static String _string(dynamic value) {
    if (value is String) return value.trim();
    if (value is num) return value.toString();
    return '';
  }
}

class PollOption {
  const PollOption({
    required this.id,
    required this.label,
    required this.votesCount,
  });

  final String id;
  final String label;
  final int votesCount;

  factory PollOption.fromJson(dynamic json) {
    if (json is String) {
      return PollOption(id: '', label: json, votesCount: 0);
    }

    if (json is Map) {
      return PollOption(
        id: _string(json['id']),
        label: _string(json['label'], fallback: _string(json['text'])),
        votesCount: _int(json['votes_count']),
      );
    }

    return const PollOption(id: '', label: '', votesCount: 0);
  }

  static String _string(dynamic value, {String fallback = ''}) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    return fallback;
  }

  static int _int(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class PostPoll {
  const PostPoll({
    required this.question,
    required this.options,
    required this.totalVotes,
    required this.viewerVoteId,
  });

  final String question;
  final List<PollOption> options;
  final int totalVotes;
  final String viewerVoteId;

  bool get hasViewerVoted => viewerVoteId.isNotEmpty;

  factory PostPoll.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    final options = rawOptions is List
        ? rawOptions.map(PollOption.fromJson).toList()
        : <PollOption>[];

    return PostPoll(
      question: _string(json['question']),
      options: options,
      totalVotes: _int(json['total_votes']),
      viewerVoteId: _string(json['viewer_vote_id']),
    );
  }

  static String _string(dynamic value) {
    if (value is String) return value.trim();
    if (value is num) return value.toString();
    return '';
  }

  static int _int(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class Post {
  const Post({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.categoryLabel,
    required this.categoryCode,
    required this.visibility,
    required this.groupId,
    required this.attachments,
    required this.poll,
    required this.likes,
    required this.comments,
    required this.shares,
    required this.viewerHasLiked,
    required this.viewerHasSaved,
    required this.createdAt,
    required this.createdAtRaw,
    required this.author,
  });

  static const _categoryLabels = {
    'discussion': 'Diskusi',
    'question': 'Diskusi',
    'achievement': 'Pencapaian',
    'resource': 'Materi',
    'material': 'Materi',
    'information': 'Informasi',
    'community_news': 'Kabar komunitas',
    'general': 'Umum',
  };

  final String id;
  final String title;
  final String body;
  final String kind;
  final String categoryLabel;
  final String categoryCode;
  final String visibility;
  final String? groupId;
  final List<PostAttachment> attachments;
  final PostPoll? poll;
  final int likes;
  final int comments;
  final int shares;
  final bool viewerHasLiked;
  final bool viewerHasSaved;
  final DateTime? createdAt;
  final String createdAtRaw;
  final AppUser author;

  List<PostAttachment> get imageAttachments =>
      attachments.where((item) => item.isImage).toList();

  String get timestampLabel => Formatters.timestamp(createdAtRaw);

  Post withPoll(PostPoll poll) {
    return Post(
      id: id,
      title: title,
      body: body,
      kind: kind,
      categoryLabel: categoryLabel,
      categoryCode: categoryCode,
      visibility: visibility,
      groupId: groupId,
      attachments: attachments,
      poll: poll,
      likes: likes,
      comments: comments,
      shares: shares,
      viewerHasLiked: viewerHasLiked,
      viewerHasSaved: viewerHasSaved,
      createdAt: createdAt,
      createdAtRaw: createdAtRaw,
      author: author,
    );
  }

  factory Post.fromJson(Map<String, dynamic> json) {
    final authorJson = json['author'];
    final rawAttachments = json['attachments'];
    final rawPoll = json['poll'];
    final createdAtRaw = _string(json['created_at']);
    final createdAt = DateTime.tryParse(createdAtRaw);

    return Post(
      id: _string(json['id']),
      title: _string(json['title']),
      body: _string(json['body'], fallback: _string(json['content'])),
      kind: _string(json['kind'], fallback: 'general'),
      categoryLabel: _categoryLabels[_string(json['category'])] ??
          _string(json['category'], fallback: 'Umum'),
      categoryCode: _string(json['category'], fallback: 'general'),
      visibility: _string(json['visibility'], fallback: 'public'),
      groupId: _string(json['group_id']).isEmpty ? null : _string(json['group_id']),
      attachments: rawAttachments is List
          ? rawAttachments
              .whereType<Map>()
              .map((item) => PostAttachment.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList()
          : const [],
      poll: rawPoll is Map
          ? PostPoll.fromJson(Map<String, dynamic>.from(rawPoll))
          : null,
      likes: _int(json['likes_count'], fallback: _int(json['likes'])),
      comments: _int(json['comments_count'], fallback: _int(json['comments'])),
      shares: _int(json['shares_count'], fallback: _int(json['shares'])),
      viewerHasLiked: _bool(
        json['viewer_has_liked'],
        fallback: _bool(json['viewer_is_liking']),
      ),
      viewerHasSaved: _bool(
        json['viewer_has_saved'],
        fallback: _bool(
          json['viewer_has_bookmarked'],
          fallback: _bool(json['viewer_is_bookmarked']),
        ),
      ),
      createdAt: createdAt,
      createdAtRaw: createdAtRaw,
      author: authorJson is Map
          ? AppUser.fromJson(Map<String, dynamic>.from(authorJson))
          : const AppUser(
              id: '',
              name: '',
              username: '',
              avatarUrl: '',
              coverUrl: '',
              bio: '',
              program: '',
              cohort: '',
              location: '',
              accountType: 'student',
              followersCount: 0,
              followingCount: 0,
              postsCount: 0,
              isFollowing: false,
            ),
    );
  }

  static String _string(dynamic value, {String fallback = ''}) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    return fallback;
  }

  static int _int(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static bool _bool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == 'true' || value == '1';
    return fallback;
  }
}
