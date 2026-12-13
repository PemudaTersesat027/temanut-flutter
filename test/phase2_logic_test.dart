import 'package:flutter_test/flutter_test.dart';
import 'package:temanut_flutter/features/agenda/application/agenda_controller.dart';
import 'package:temanut_flutter/features/agenda/domain/agenda_event.dart';
import 'package:temanut_flutter/features/feed/presentation/widgets/post_composer_sheet.dart';
import 'package:temanut_flutter/features/groups/application/groups_controller.dart';
import 'package:temanut_flutter/features/learning/domain/course.dart';

void main() {
  group('Agenda month helpers', () {
    test('agendaMonthKey pads single-digit months', () {
      expect(agendaMonthKey(DateTime(2026, 3, 9)), '2026-03');
      expect(agendaMonthKey(DateTime(2026, 12, 1)), '2026-12');
    });

    test('agendaMonthStart always lands on the first day', () {
      final start = agendaMonthStart('2026-07');
      expect(start, DateTime(2026, 7, 1));
    });

    test('agendaMonthStart falls back to a valid month for bad keys', () {
      final start = agendaMonthStart('not-a-month');
      expect(start.day, 1);
      expect(start.month, inInclusiveRange(1, 12));
    });
  });

  group('AgendaEvent', () {
    test('parses the API shape and localises timestamps', () {
      final event = AgendaEvent.fromJson({
        'id': 12,
        'title': '  Ujian akhir  ',
        'type': 'deadline',
        'starts_at': '2026-07-01T09:00:00+07:00',
        'ends_at': null,
        'notes': null,
        'course_id': '',
      });

      expect(event.id, '12');
      expect(event.title, 'Ujian akhir');
      expect(event.typeLabel, 'Deadline');
      expect(event.startsAt, DateTime.parse('2026-07-01T09:00:00+07:00').toLocal());
      expect(event.endsAt, isNull);
      expect(event.notes, '');
    });

    test('defaults unknown types to a personal agenda', () {
      final event = AgendaEvent.fromJson({
        'id': 'a',
        'title': 'Belanja',
        'type': '',
      });

      expect(event.type, 'personal');
      expect(event.typeLabel, 'Agenda pribadi');
    });
  });

  group('Group category mapping', () {
    test('maps UI labels to API codes', () {
      expect(groupCategoryCode('Program studi'), 'study_program');
      expect(groupCategoryCode('Mata kuliah'), 'course');
      expect(groupCategoryCode('Angkatan'), 'cohort');
      expect(groupCategoryCode('Minat'), 'interest');
      expect(groupCategoryCode('Umum'), 'general');
      expect(groupCategoryCode('Semua'), isNull);
    });
  });

  group('Course model', () {
    test('parses type and description from the API shape', () {
      final course = Course.fromJson({
        'id': 'crs_01',
        'code': ' MKDU4110 ',
        'name': 'Bahasa Indonesia',
        'type': 'TUTON',
        'description': 'Mata kuliah wajib.',
        'progress_percent': 40,
        'next_item': 'Modul 2',
      });

      expect(course.id, 'crs_01');
      expect(course.code, 'MKDU4110');
      expect(course.type, 'tuton');
      expect(course.typeLabel, 'Tuton');
      expect(course.description, 'Mata kuliah wajib.');
      expect(course.progressFraction, 0.4);
    });

    test('keeps older payloads without type working', () {
      final course = Course.fromJson({
        'id': 'crs_02',
        'code': 'MKP1',
        'name': 'Praktik',
        'progress_percent': 120,
        'next_item': null,
      });

      expect(course.type, '');
      expect(course.typeLabel, '');
      expect(course.description, '');
      expect(course.progressFraction, 1.0);
    });

    test('labels every supported course type', () {
      String labelFor(String type) => Course.fromJson({
            'id': 'crs_03',
            'code': 'MK',
            'name': 'Mata kuliah',
            'type': type,
            'progress_percent': 0,
            'next_item': null,
          }).typeLabel;

      expect(labelFor('tuton'), 'Tuton');
      expect(labelFor('praktik'), 'Praktik');
      expect(labelFor('berpraktik'), 'Berpraktik');
      expect(labelFor('unknown'), '');
    });
  });

  group('Composer category mapping', () {
    test('maps labels to post kinds', () {
      expect(composerKindFor('Diskusi', poll: false), 'discussion');
      expect(composerKindFor('Pencapaian', poll: false), 'achievement');
      expect(composerKindFor('Materi', poll: false), 'material');
      expect(composerKindFor('Umum', poll: false), 'general');
    });

    test('a poll wins over the selected category', () {
      expect(composerKindFor('Materi', poll: true), 'poll');
    });

    test('maps API codes back to labels', () {
      expect(composerLabelFromCode('question'), 'Diskusi');
      expect(composerLabelFromCode('resource'), 'Materi');
      expect(composerLabelFromCode('achievement'), 'Pencapaian');
      expect(composerLabelFromCode(null), 'Umum');
    });
  });
}
