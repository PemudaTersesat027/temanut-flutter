import '../../auth/domain/app_user.dart';

class SuggestedAccount {
  const SuggestedAccount({required this.user, required this.reason});

  final AppUser user;
  final String reason;

  factory SuggestedAccount.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    final reason = json['reason'];

    String reasonLabel = '';
    if (reason is String) {
      reasonLabel = reason;
    } else if (reason is Map) {
      reasonLabel = _string(reason['label'], fallback: _string(reason['code']));
    }

    return SuggestedAccount(
      user: userJson is Map
          ? AppUser.fromJson(Map<String, dynamic>.from(userJson))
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
      reason: reasonLabel,
    );
  }

  static String _string(dynamic value, {String fallback = ''}) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return fallback;
  }
}
