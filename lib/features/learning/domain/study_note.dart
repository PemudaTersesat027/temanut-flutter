class StudyNote {
  const StudyNote({
    required this.id,
    required this.title,
    required this.body,
    required this.courseId,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final String courseId;
  final String updatedAt;

  factory StudyNote.fromJson(Map<String, dynamic> json) {
    return StudyNote(
      id: _string(json['id']),
      title: _string(json['title']),
      body: _string(json['body']),
      courseId: _string(json['course_id']),
      updatedAt: _string(json['updated_at']),
    );
  }

  StudyNote copyWith({String? title, String? body}) {
    return StudyNote(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      courseId: courseId,
      updatedAt: updatedAt,
    );
  }

  static String _string(dynamic value) {
    if (value is String) return value.trim();
    return '';
  }
}
