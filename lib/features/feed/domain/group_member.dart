import '../../auth/domain/app_user.dart';

class GroupMember {
  const GroupMember({
    required this.user,
    required this.role,
  });

  final AppUser user;
  final String role;

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final user = rawUser is Map
        ? AppUser.fromJson(Map<String, dynamic>.from(rawUser))
        : AppUser.fromJson(json);

    return GroupMember(
      user: user,
      role: _string(json['role']),
    );
  }

  static String _string(dynamic value) {
    if (value is String) return value.trim();
    return '';
  }
}
