class AgendaEvent {
  const AgendaEvent({
    required this.id,
    required this.title,
    required this.type,
    required this.startsAt,
    required this.endsAt,
    required this.notes,
    required this.courseId,
  });

  final String id;
  final String title;

  /// One of `study`, `deadline`, or `personal`.
  final String type;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String notes;
  final String courseId;

  String get typeLabel {
    return switch (type) {
      'deadline' => 'Deadline',
      'study' => 'Belajar',
      _ => 'Agenda pribadi',
    };
  }

  factory AgendaEvent.fromJson(Map<String, dynamic> json) {
    return AgendaEvent(
      id: _string(json['id']),
      title: _string(json['title']),
      type: _string(json['type']).isEmpty ? 'personal' : _string(json['type']),
      startsAt: _dateTime(json['starts_at']),
      endsAt: _dateTime(json['ends_at']),
      notes: _string(json['notes']),
      courseId: _string(json['course_id']),
    );
  }

  static String _string(dynamic value) {
    if (value is String) return value.trim();
    if (value is num) return value.toString();
    return '';
  }

  static DateTime? _dateTime(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toLocal();
  }
}
