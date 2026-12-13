import '../../../core/utils/formatters.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.coverUrl,
    required this.bio,
    required this.program,
    required this.cohort,
    required this.location,
    required this.accountType,
    required this.followersCount,
    required this.followingCount,
    required this.postsCount,
    required this.isFollowing,
    this.raw = const {},
  });

  final String id;
  final String name;

  /// Display handle, including the leading `@`.
  final String username;
  final String avatarUrl;
  final String coverUrl;
  final String bio;
  final String program;
  final String cohort;
  final String location;
  final String accountType;
  final int followersCount;
  final int followingCount;
  final int postsCount;
  final bool isFollowing;

  /// Original server payload, cached for session restore.
  final Map<String, dynamic> raw;

  String get handle => username;
  String get handleWithoutAt => Formatters.withoutAt(username);
  bool get isAi => accountType == 'ai';
  bool get isOfficial =>
      accountType == 'official' || accountType == 'developer';

  String get accountTypeLabel {
    switch (accountType) {
      case 'developer':
        return 'Developer · TemanUT';
      case 'official':
        return 'Official · TemanUT';
      default:
        return '';
    }
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: _string(json['id']),
      name: _string(json['name'], fallback: _string(json['full_name'])),
      username: Formatters.handle(_string(json['username'])),
      avatarUrl: _string(json['avatar_url'], fallback: _string(json['avatar'])),
      coverUrl: _string(json['cover_url'], fallback: _string(json['cover'])),
      bio: _string(json['bio']),
      program: _string(
        json['study_program'],
        fallback: _string(json['program']),
      ),
      cohort: _string(json['cohort']),
      location: _string(json['location']),
      accountType: _string(json['account_type'], fallback: 'student'),
      followersCount: _int(json['followers_count']),
      followingCount: _int(json['following_count']),
      postsCount: _int(json['posts_count']),
      isFollowing: _bool(json['viewer_is_following']),
      raw: json,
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

  static bool _bool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == 'true' || value == '1';
    return false;
  }
}
