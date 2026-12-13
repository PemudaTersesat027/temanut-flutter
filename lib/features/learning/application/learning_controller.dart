import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/course.dart';
import '../domain/study_note.dart';

enum LearningStatus { loading, ready, error }

class CoursesState {
  const CoursesState({
    required this.status,
    this.courses = const [],
    this.error,
    this.nextCursor,
    this.hasMore = false,
    this.loadingMore = false,
  });

  factory CoursesState.initial() {
    return const CoursesState(status: LearningStatus.loading);
  }

  final LearningStatus status;
  final List<Course> courses;
  final String? error;
  final String? nextCursor;
  final bool hasMore;
  final bool loadingMore;

  CoursesState copyWith({
    LearningStatus? status,
    List<Course>? courses,
    String? error,
    bool clearError = false,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    bool? loadingMore,
  }) {
    return CoursesState(
      status: status ?? this.status,
      courses: courses ?? this.courses,
      error: clearError ? null : (error ?? this.error),
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

final coursesControllerProvider =
    NotifierProvider.autoDispose<CoursesController, CoursesState>(
  CoursesController.new,
);

class CoursesController extends Notifier<CoursesState> {
  int _requestId = 0;

  @override
  CoursesState build() {
    Future.microtask(() {
      if (ref.mounted) _load();
    });
    return CoursesState.initial();
  }

  Future<void> refresh() => _load();

  Future<void> retry() => _load();

  Future<void> _load() async {
    if (!ref.mounted) return;
    final request = ++_requestId;
    state = state.copyWith(status: LearningStatus.loading, clearError: true);

    try {
      final result =
          await ref.read(learningRepositoryProvider).getCourses();
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: LearningStatus.ready,
        courses: result.items,
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        clearError: true,
      );
    } on ApiException catch (error) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: LearningStatus.error,
        error: error.message,
      );
    } catch (_) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: LearningStatus.error,
        error: 'Gagal memuat mata kuliah. Periksa koneksi dan coba lagi.',
      );
    }
  }

  Future<String?> create({
    required String name,
    required String code,
    required String type,
    String? description,
    DateTime? startDate,
  }) async {
    try {
      final course = await ref.read(learningRepositoryProvider).createCourse(
            name: name,
            code: code,
            type: type,
            description: description,
            startDate: startDate,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(
        status: LearningStatus.ready,
        courses: [course, ...state.courses],
        clearError: true,
      );
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Mata kuliah gagal ditambahkan. Coba lagi.';
    }
  }

  Future<String?> loadMore() async {
    if (state.loadingMore || !state.hasMore || state.nextCursor == null) {
      return null;
    }

    state = state.copyWith(loadingMore: true);
    try {
      final result = await ref
          .read(learningRepositoryProvider)
          .getCourses(cursor: state.nextCursor);
      if (!ref.mounted) return null;
      state = state.copyWith(
        status: LearningStatus.ready,
        courses: [...state.courses, ...result.items],
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        loadingMore: false,
      );
      return null;
    } on ApiException catch (error) {
      if (!ref.mounted) return null;
      state = state.copyWith(loadingMore: false);
      return error.message;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(loadingMore: false);
      return 'Gagal memuat mata kuliah berikutnya.';
    }
  }
}

enum CourseDetailStatus { loading, ready, error }

class CourseDetailState {
  const CourseDetailState({
    required this.status,
    this.course,
    this.modules = const [],
    this.tasks = const [],
    this.materials = const [],
    this.error,
  });

  factory CourseDetailState.initial() {
    return const CourseDetailState(status: CourseDetailStatus.loading);
  }

  final CourseDetailStatus status;
  final Course? course;
  final List<CourseModule> modules;
  final List<CourseTask> tasks;
  final List<CourseMaterial> materials;
  final String? error;

  CourseDetailState copyWith({
    CourseDetailStatus? status,
    Course? course,
    List<CourseModule>? modules,
    List<CourseTask>? tasks,
    List<CourseMaterial>? materials,
    String? error,
    bool clearError = false,
  }) {
    return CourseDetailState(
      status: status ?? this.status,
      course: course ?? this.course,
      modules: modules ?? this.modules,
      tasks: tasks ?? this.tasks,
      materials: materials ?? this.materials,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final courseDetailControllerProvider = NotifierProvider.autoDispose
    .family<CourseDetailController, CourseDetailState, String>(
  CourseDetailController.new,
);

class CourseDetailController extends Notifier<CourseDetailState> {
  CourseDetailController(this.courseId);

  final String courseId;

  @override
  CourseDetailState build() {
    Future.microtask(() {
      if (ref.mounted) _load();
    });
    return CourseDetailState.initial();
  }

  Future<void> refresh() => _load();

  Future<void> retry() => _load();

  Future<void> _load() async {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: CourseDetailStatus.loading,
      clearError: true,
    );

    try {
      final repository = ref.read(learningRepositoryProvider);
      final detail = await repository.getCourse(courseId);
      final tasks = await repository.getTasks(courseId);
      final materials = await repository.getMaterials(courseId);
      if (!ref.mounted) return;

      state = state.copyWith(
        status: CourseDetailStatus.ready,
        course: detail.course,
        modules: [...detail.modules]
          ..sort((a, b) => a.position.compareTo(b.position)),
        tasks: tasks.items,
        materials: materials.items,
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: CourseDetailStatus.error,
        error: error.message,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: CourseDetailStatus.error,
        error: 'Gagal memuat mata kuliah. Periksa koneksi dan coba lagi.',
      );
    }
  }
}

enum NotesStatus { loading, ready, error }

class NotesState {
  const NotesState({
    required this.status,
    this.notes = const [],
    this.error,
    this.nextCursor,
    this.hasMore = false,
    this.loadingMore = false,
  });

  factory NotesState.initial() {
    return const NotesState(status: NotesStatus.loading);
  }

  final NotesStatus status;
  final List<StudyNote> notes;
  final String? error;
  final String? nextCursor;
  final bool hasMore;
  final bool loadingMore;

  NotesState copyWith({
    NotesStatus? status,
    List<StudyNote>? notes,
    String? error,
    bool clearError = false,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    bool? loadingMore,
  }) {
    return NotesState(
      status: status ?? this.status,
      notes: notes ?? this.notes,
      error: clearError ? null : (error ?? this.error),
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

/// Keyed by course id; an empty key lists every note of the viewer.
final notesControllerProvider = NotifierProvider.autoDispose
    .family<NotesController, NotesState, String>(NotesController.new);

class NotesController extends Notifier<NotesState> {
  NotesController(this.courseId);

  final String courseId;

  @override
  NotesState build() {
    Future.microtask(() {
      if (ref.mounted) _load();
    });
    return NotesState.initial();
  }

  Future<void> refresh() => _load();

  Future<void> retry() => _load();

  Future<void> _load() async {
    if (!ref.mounted) return;
    state = state.copyWith(status: NotesStatus.loading, clearError: true);

    try {
      final result = await ref.read(learningRepositoryProvider).getNotes(
            courseId: courseId,
          );
      if (!ref.mounted) return;
      state = state.copyWith(
        status: NotesStatus.ready,
        notes: result.items,
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        clearError: true,
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(status: NotesStatus.error, error: error.message);
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: NotesStatus.error,
        error: 'Gagal memuat catatan. Periksa koneksi dan coba lagi.',
      );
    }
  }

  Future<String?> loadMore() async {
    if (state.loadingMore || !state.hasMore || state.nextCursor == null) {
      return null;
    }

    state = state.copyWith(loadingMore: true);
    try {
      final result = await ref.read(learningRepositoryProvider).getNotes(
            courseId: courseId,
            cursor: state.nextCursor,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(
        status: NotesStatus.ready,
        notes: [...state.notes, ...result.items],
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        loadingMore: false,
      );
      return null;
    } on ApiException catch (error) {
      if (!ref.mounted) return null;
      state = state.copyWith(loadingMore: false);
      return error.message;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(loadingMore: false);
      return 'Gagal memuat catatan berikutnya.';
    }
  }

  Future<String?> create({
    required String title,
    required String body,
  }) async {
    try {
      final note = await ref.read(learningRepositoryProvider).createNote(
            courseId: courseId,
            title: title,
            body: body,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(
        status: NotesStatus.ready,
        notes: [note, ...state.notes],
        clearError: true,
      );
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Catatan gagal disimpan. Coba lagi.';
    }
  }

  Future<String?> update(
    StudyNote note, {
    required String title,
    required String body,
  }) async {
    try {
      final updated = await ref.read(learningRepositoryProvider).updateNote(
            note.id,
            title: title,
            body: body,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(
        notes: [
          for (final item in state.notes)
            item.id == updated.id ? updated : item,
        ],
        clearError: true,
      );
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Catatan gagal diperbarui. Coba lagi.';
    }
  }

  Future<String?> delete(String noteId) async {
    try {
      await ref.read(learningRepositoryProvider).deleteNote(noteId);
      if (!ref.mounted) return null;
      state = state.copyWith(
        notes: state.notes.where((item) => item.id != noteId).toList(),
        clearError: true,
      );
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Catatan gagal dihapus. Coba lagi.';
    }
  }
}
