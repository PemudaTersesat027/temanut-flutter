class Course {
  const Course({
    required this.id,
    required this.code,
    required this.name,
    required this.progressPercent,
    required this.nextItem,
    this.type = '',
    this.description = '',
  });

  final String id;
  final String code;
  final String name;
  final int progressPercent;
  final String nextItem;
  final String type;
  final String description;

  double get progressFraction =>
      (progressPercent.clamp(0, 100)) / 100;

  String get typeLabel {
    switch (type) {
      case 'tuton':
        return 'Tuton';
      case 'praktik':
        return 'Praktik';
      case 'berpraktik':
        return 'Berpraktik';
      default:
        return '';
    }
  }

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: _string(json['id']),
      code: _string(json['code']),
      name: _string(json['name']),
      progressPercent: _int(json['progress_percent']).clamp(0, 100),
      nextItem: _string(json['next_item']),
      type: _string(json['type']).toLowerCase(),
      description: _string(json['description']),
    );
  }
}

class CourseModule {
  const CourseModule({
    required this.id,
    required this.title,
    required this.position,
  });

  final String id;
  final String title;
  final int position;

  factory CourseModule.fromJson(Map<String, dynamic> json) {
    return CourseModule(
      id: _string(json['id']),
      title: _string(json['title']),
      position: _int(json['position']),
    );
  }
}

class CourseTask {
  const CourseTask({
    required this.id,
    required this.title,
    required this.description,
    required this.dueAt,
  });

  final String id;
  final String title;
  final String description;
  final String dueAt;

  factory CourseTask.fromJson(Map<String, dynamic> json) {
    return CourseTask(
      id: _string(json['id']),
      title: _string(json['title']),
      description: _string(json['description']),
      dueAt: _string(json['due_at']),
    );
  }
}

class CourseMaterial {
  const CourseMaterial({
    required this.id,
    required this.title,
    required this.body,
  });

  final String id;
  final String title;
  final String body;

  factory CourseMaterial.fromJson(Map<String, dynamic> json) {
    return CourseMaterial(
      id: _string(json['id']),
      title: _string(json['title']),
      body: _string(json['body']),
    );
  }
}

class CourseDetail {
  const CourseDetail({
    required this.course,
    required this.modules,
    required this.nextCursor,
    required this.hasMore,
  });

  final Course course;
  final List<CourseModule> modules;
  final String? nextCursor;
  final bool hasMore;
}

String _string(dynamic value) {
  if (value is String) return value.trim();
  if (value is num) return value.toString();
  return '';
}

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
