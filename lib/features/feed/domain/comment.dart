import '../../../core/utils/formatters.dart';

class PostComment {
  const PostComment({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.text,
    required this.createdAt,
    required this.likes,
    required this.authorType,
    required this.label,
  });

  final String id;
  final String name;
  final String username;
  final String avatarUrl;
  final String text;
  final String createdAt;
  final int likes;
  final String authorType;
  final String label;

  bool get isAi => authorType == 'ai';
  String get timestampLabel => Formatters.timestamp(createdAt);

  factory PostComment.fromJson(Map<String, dynamic> json) {
    final author = json['author'];
    final authorMap =
        author is Map ? Map<String, dynamic>.from(author) : const {};

    return PostComment(
      id: _string(json['id']),
      name: _string(
        authorMap['name'],
        fallback: _string(authorMap['full_name']),
      ),
      username: Formatters.handle(_string(authorMap['username'])),
      avatarUrl: _string(authorMap['avatar_url']),
      text: _string(json['body'], fallback: _string(json['content'])),
      createdAt: _string(json['created_at']),
      likes: _int(json['likes_count']),
      authorType: _string(authorMap['account_type'], fallback: 'student'),
      label: _string(authorMap['display_label']),
    );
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
