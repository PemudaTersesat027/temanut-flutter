import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/agenda_event.dart';

enum AgendaStatus { loading, ready, error }

DateTime agendaMonthStart(String monthKey) {
  final parts = monthKey.split('-');
  final year = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? DateTime.now().year;
  final month = int.tryParse(parts.length > 1 ? parts[1] : '') ?? DateTime.now().month;
  return DateTime(year, month, 1);
}

String agendaMonthKey(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}';
}

class AgendaState {
  const AgendaState({
    required this.status,
    this.events = const [],
    this.error,
    this.nextCursor,
    this.hasMore = false,
    this.loadingMore = false,
  });

  factory AgendaState.initial() {
    return const AgendaState(status: AgendaStatus.loading);
  }

  final AgendaStatus status;
  final List<AgendaEvent> events;
  final String? error;
  final String? nextCursor;
  final bool hasMore;
  final bool loadingMore;

  AgendaState copyWith({
    AgendaStatus? status,
    List<AgendaEvent>? events,
    String? error,
    bool clearError = false,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    bool? loadingMore,
  }) {
    return AgendaState(
      status: status ?? this.status,
      events: events ?? this.events,
      error: clearError ? null : (error ?? this.error),
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

/// Keyed by `yyyy-MM`; holds every agenda event of that visible month.
final agendaControllerProvider = NotifierProvider.autoDispose
    .family<AgendaController, AgendaState, String>(AgendaController.new);

/// Month and day currently in view on the agenda screen, so the shell-wide
/// floating action can open the editor on the same context.
class AgendaComposerTarget {
  const AgendaComposerTarget({required this.monthKey, required this.date});

  final String monthKey;
  final DateTime date;
}

final agendaComposerTargetProvider =
    NotifierProvider<AgendaComposerTargetController, AgendaComposerTarget>(
  AgendaComposerTargetController.new,
);

class AgendaComposerTargetController
    extends Notifier<AgendaComposerTarget> {
  @override
  AgendaComposerTarget build() {
    final now = DateTime.now();
    return AgendaComposerTarget(
      monthKey: agendaMonthKey(now),
      date: DateTime(now.year, now.month, now.day),
    );
  }

  void update({required String monthKey, required DateTime date}) {
    final day = DateTime(date.year, date.month, date.day);
    if (state.monthKey == monthKey && state.date == day) return;
    state = AgendaComposerTarget(monthKey: monthKey, date: day);
  }
}

class AgendaController extends Notifier<AgendaState> {
  AgendaController(this.monthKey);

  final String monthKey;
  int _requestId = 0;

  DateTime get _from => agendaMonthStart(monthKey);

  DateTime get _to => DateTime(_from.year, _from.month + 1, 1);

  @override
  AgendaState build() {
    Future.microtask(() {
      if (ref.mounted) _load();
    });
    return AgendaState.initial();
  }

  Future<void> refresh() => _load();

  Future<void> retry() => _load();

  Future<void> _load() async {
    if (!ref.mounted) return;
    final request = ++_requestId;
    state = state.copyWith(status: AgendaStatus.loading, clearError: true);

    try {
      final result = await ref.read(agendaRepositoryProvider).getAgenda(
            from: _from,
            to: _to,
          );
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: AgendaStatus.ready,
        events: result.items,
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        hasMore: result.hasMore,
        clearError: true,
      );
    } on ApiException catch (error) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: AgendaStatus.error,
        error: error.message,
      );
    } catch (_) {
      if (!ref.mounted || request != _requestId) return;
      state = state.copyWith(
        status: AgendaStatus.error,
        error: 'Gagal memuat agenda. Periksa koneksi dan coba lagi.',
      );
    }
  }

  Future<String?> loadMore() async {
    if (state.loadingMore || !state.hasMore || state.nextCursor == null) {
      return null;
    }

    state = state.copyWith(loadingMore: true);
    try {
      final result = await ref.read(agendaRepositoryProvider).getAgenda(
            from: _from,
            to: _to,
            cursor: state.nextCursor,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(
        status: AgendaStatus.ready,
        events: [...state.events, ...result.items],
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
      return 'Gagal memuat agenda berikutnya.';
    }
  }

  Future<String?> create({
    required String title,
    required String type,
    required DateTime startsAt,
    DateTime? endsAt,
    String? notes,
  }) async {
    try {
      final event = await ref.read(agendaRepositoryProvider).createEvent(
            title: title,
            type: type,
            startsAt: startsAt,
            endsAt: endsAt,
            notes: notes,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(
        status: AgendaStatus.ready,
        events: _sorted([...state.events, event]),
        clearError: true,
      );
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Agenda gagal disimpan. Coba lagi.';
    }
  }

  Future<String?> update(
    AgendaEvent event, {
    required String title,
    required String type,
    required DateTime startsAt,
    DateTime? endsAt,
    String? notes,
  }) async {
    try {
      final updated = await ref.read(agendaRepositoryProvider).updateEvent(
            event.id,
            title: title,
            type: type,
            startsAt: startsAt,
            endsAt: endsAt,
            notes: notes,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(
        events: _sorted([
          for (final item in state.events)
            item.id == updated.id ? updated : item,
        ]),
        clearError: true,
      );
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Agenda gagal diperbarui. Coba lagi.';
    }
  }

  Future<String?> delete(String eventId) async {
    try {
      await ref.read(agendaRepositoryProvider).deleteEvent(eventId);
      if (!ref.mounted) return null;
      state = state.copyWith(
        events: state.events.where((item) => item.id != eventId).toList(),
        clearError: true,
      );
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Agenda gagal dihapus. Coba lagi.';
    }
  }

  List<AgendaEvent> _sorted(List<AgendaEvent> items) {
    final copy = [...items];
    copy.sort((a, b) {
      final left = a.startsAt;
      final right = b.startsAt;
      if (left == null && right == null) return 0;
      if (left == null) return 1;
      if (right == null) return -1;
      return left.compareTo(right);
    });
    return copy;
  }
}
