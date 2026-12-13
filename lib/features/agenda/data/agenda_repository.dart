import '../../../core/network/api_client.dart';
import '../../feed/domain/paged_result.dart';
import '../domain/agenda_event.dart';

class AgendaRepository {
  const AgendaRepository(this._api);

  final ApiClient _api;

  Future<PagedResult<AgendaEvent>> getAgenda({
    required DateTime from,
    required DateTime to,
    String? cursor,
    int limit = 50,
  }) async {
    final envelope = await _api.get(
      '/api/v1/agenda',
      query: {
        'from': _isoUtc(from),
        'to': _isoUtc(to),
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    return PagedResult.fromEnvelope(
      envelope.data,
      envelope.meta,
      AgendaEvent.fromJson,
    );
  }

  Future<AgendaEvent> createEvent({
    required String title,
    required String type,
    required DateTime startsAt,
    DateTime? endsAt,
    String? notes,
    String? courseId,
  }) async {
    final envelope = await _api.post(
      '/api/v1/agenda',
      body: {
        'title': title,
        'type': type,
        'starts_at': _isoUtc(startsAt),
        'ends_at': endsAt == null ? null : _isoUtc(endsAt),
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (courseId != null && courseId.isNotEmpty) 'course_id': courseId,
      },
    );

    return _eventFrom(envelope);
  }

  Future<AgendaEvent> updateEvent(
    String eventId, {
    required String title,
    required String type,
    required DateTime startsAt,
    DateTime? endsAt,
    String? notes,
  }) async {
    final envelope = await _api.patch(
      '/api/v1/agenda/${Uri.encodeComponent(eventId)}',
      body: {
        'title': title,
        'type': type,
        'starts_at': _isoUtc(startsAt),
        'ends_at': endsAt == null ? null : _isoUtc(endsAt),
        'notes': notes == null || notes.trim().isEmpty ? null : notes.trim(),
      },
    );

    return _eventFrom(envelope);
  }

  Future<void> deleteEvent(String eventId) async {
    await _api.delete('/api/v1/agenda/${Uri.encodeComponent(eventId)}');
  }

  AgendaEvent _eventFrom(ApiEnvelope envelope) {
    final agenda = envelope.dataMap['agenda'];
    final payload =
        agenda is Map ? Map<String, dynamic>.from(agenda) : envelope.dataMap;
    return AgendaEvent.fromJson(payload);
  }

  String _isoUtc(DateTime value) => value.toUtc().toIso8601String();
}
