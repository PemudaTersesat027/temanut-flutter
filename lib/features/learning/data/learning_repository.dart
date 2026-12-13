import '../../../core/network/api_client.dart';
import '../../feed/domain/paged_result.dart';
import '../domain/course.dart';
import '../domain/study_note.dart';

class LearningRepository {
  const LearningRepository(this._api);

  final ApiClient _api;

  Future<PagedResult<Course>> getCourses({
    String? cursor,
    int limit = 20,
  }) async {
    final envelope = await _api.get(
      '/api/v1/courses',
      query: {
        'scope': 'enrolled',
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      Course.fromJson,
    );
  }

  Future<CourseDetail> getCourse(
    String courseId, {
    String? cursor,
    int limit = 50,
  }) async {
    final envelope = await _api.get(
      '/api/v1/courses/${Uri.encodeComponent(courseId)}',
      query: {
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    final data = envelope.dataMap;
    final rawCourse = data['course'];
    final course = Course.fromJson(
      rawCourse is Map ? Map<String, dynamic>.from(rawCourse) : data,
    );
    final rawModules = data['modules'];
    final modules = rawModules is List
        ? rawModules
            .whereType<Map>()
            .map((item) => CourseModule.fromJson(Map<String, dynamic>.from(item)))
            .toList()
        : <CourseModule>[];

    final meta = envelope.meta;
    final nextCursor = meta['next_cursor'];
    final hasMore = meta['has_more'];

    return CourseDetail(
      course: course,
      modules: modules,
      nextCursor: nextCursor is String && nextCursor.isNotEmpty
          ? nextCursor
          : null,
      hasMore: hasMore == true || hasMore == 1 || hasMore == 'true',
    );
  }

  Future<Course> createCourse({
    required String name,
    required String code,
    required String type,
    String? description,
    DateTime? startDate,
  }) async {
    final trimmedDescription = description?.trim();
    final envelope = await _api.post(
      '/api/v1/courses',
      body: {
        'name': name,
        'code': code,
        'type': type,
        if (trimmedDescription != null && trimmedDescription.isNotEmpty)
          'description': trimmedDescription,
        if (startDate != null) 'start_date': _dateOnly(startDate),
      },
    );

    final rawCourse = envelope.dataMap['course'];
    return Course.fromJson(
      rawCourse is Map
          ? Map<String, dynamic>.from(rawCourse)
          : envelope.dataMap,
    );
  }

  Future<PagedResult<CourseTask>> getTasks(
    String courseId, {
    String? cursor,
    int limit = 50,
  }) async {
    final envelope = await _api.get(
      '/api/v1/courses/${Uri.encodeComponent(courseId)}/tasks',
      query: {
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      CourseTask.fromJson,
    );
  }

  Future<PagedResult<CourseMaterial>> getMaterials(
    String courseId, {
    String? cursor,
    int limit = 50,
  }) async {
    final envelope = await _api.get(
      '/api/v1/courses/${Uri.encodeComponent(courseId)}/materials',
      query: {
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      CourseMaterial.fromJson,
    );
  }

  Future<PagedResult<StudyNote>> getNotes({
    String? courseId,
    String? cursor,
    int limit = 20,
  }) async {
    final envelope = await _api.get(
      '/api/v1/notes',
      query: {
        if (courseId != null && courseId.isNotEmpty) 'course_id': courseId,
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      StudyNote.fromJson,
    );
  }

  Future<StudyNote> createNote({
    String? courseId,
    required String title,
    required String body,
  }) async {
    final envelope = await _api.post(
      '/api/v1/notes',
      body: {
        if (courseId != null && courseId.isNotEmpty) 'course_id': courseId,
        'title': title,
        'body': body,
      },
    );

    return _noteFrom(envelope);
  }

  Future<StudyNote> updateNote(
    String noteId, {
    required String title,
    required String body,
  }) async {
    final envelope = await _api.patch(
      '/api/v1/notes/${Uri.encodeComponent(noteId)}',
      body: {'title': title, 'body': body},
    );

    return _noteFrom(envelope);
  }

  Future<void> deleteNote(String noteId) async {
    await _api.delete('/api/v1/notes/${Uri.encodeComponent(noteId)}');
  }

  StudyNote _noteFrom(ApiEnvelope envelope) {
    final note = envelope.dataMap['note'];
    final payload = note is Map
        ? Map<String, dynamic>.from(note)
        : envelope.dataMap;
    return StudyNote.fromJson(payload);
  }

  String _dateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-$month-$day';
  }
}
