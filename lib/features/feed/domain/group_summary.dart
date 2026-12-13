class GroupSummary {
  const GroupSummary({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryLabel,
    required this.privacy,
    required this.coverUrl,
    required this.avatarUrl,
    required this.memberCount,
    required this.membersLabel,
    required this.isMember,
    required this.role,
  });

  static const _categoryLabels = {
    'study_program': 'Program studi',
    'course': 'Mata kuliah',
    'cohort': 'Angkatan',
    'interest': 'Minat',
    'general': 'Umum',
  };

  final String id;
  final String name;
  final String description;
  final String categoryLabel;
  final String privacy;
  final String coverUrl;
  final String avatarUrl;
  final int memberCount;
  final String membersLabel;
  final bool isMember;
  final String role;

  String get initial =>
      name.trim().isEmpty ? 'G' : name.trim().substring(0, 1).toUpperCase();

  GroupSummary copyWith({
    int? memberCount,
    bool? isMember,
    String? role,
  }) {
    final count = memberCount ?? this.memberCount;
    return GroupSummary(
      id: id,
      name: name,
      description: description,
      categoryLabel: categoryLabel,
      privacy: privacy,
      coverUrl: coverUrl,
      avatarUrl: avatarUrl,
      memberCount: count,
      membersLabel: _compact(count),
      isMember: isMember ?? this.isMember,
      role: role ?? this.role,
    );
  }

  factory GroupSummary.fromJson(Map<String, dynamic> json) {
    final rawCount = _int(json['members_count']);

    return GroupSummary(
      id: _string(json['id']),
      name: _string(json['name']),
      description: _string(json['description']),
      categoryLabel: _categoryLabels[_string(json['category'])] ??
          _string(json['category']),
      privacy: _string(json['privacy']),
      coverUrl: _string(json['cover_url']),
      avatarUrl: _string(json['avatar_url']),
      memberCount: rawCount,
      membersLabel: _compact(rawCount),
      isMember: _bool(json['viewer_is_member']),
      role: _string(json['viewer_role']),
    );
  }

  static String _compact(int count) {
    if (count < 1000) return count.toString();
    final value = count / 1000;
    final formatted = value.toStringAsFixed(1).replaceAll('.', ',');
    return '${formatted.replaceAll(',0', '')} rb';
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

  static bool _bool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == 'true' || value == '1';
    return false;
  }
}
