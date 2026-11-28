import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/auth/teacher_workspace.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/parent/update_store.dart';

Student pupil(String id) => Student.fromJson({
  'id': id,
  'full_name': id,
  'track': 'reading',
  'mushaf_layout': 'madani15',
  'created_at': '2026-11-27',
});

FamilyMessage update(String pupil, String id, MessageStatus status) =>
    FamilyMessage.fromJson({
      'student_id': pupil,
      'id': id,
      'session_id': 'lesson-$id',
      'language': 'en',
      'body': 'Example update',
      'created_at': '2026-11-27',
      'status': status.name,
    });

void main() {
  test('appointment and recent sorting keep pupils without dates last', () {
    final pupils = ['Zayd', 'Ahmed', 'Maryam'].map(pupil).toList();
    final dates = {
      'Ahmed': DateTime(2026, 11, 28),
      'Zayd': DateTime(2026, 11, 27),
    };
    expect(
      filterPupils(
        pupils,
        upcoming: dates,
        sort: StudentSort.nextLesson,
      ).map((s) => s.id),
      ['Zayd', 'Ahmed', 'Maryam'],
    );
    expect(
      filterPupils(
        pupils,
        recent: dates,
        sort: StudentSort.recentLesson,
      ).map((s) => s.id),
      ['Ahmed', 'Zayd', 'Maryam'],
    );
    expect(
      filterPupils(
        pupils,
        upcoming: dates,
        filter: StudentFilter.scheduled,
      ).map((s) => s.id),
      ['Ahmed', 'Zayd'],
    );
    expect(pupils.first.id, 'Zayd');
  });

  test('each pupil appears once per inbox and keeps every matching update', () {
    final messages = [
      update('Ahmed', '4', MessageStatus.draft),
      update('Maryam', '3', MessageStatus.draft),
      update('Ahmed', '2', MessageStatus.sent),
      update('Ahmed', '1', MessageStatus.draft),
    ];
    final drafts = pupilUpdateThreads(messages, MessageStatus.draft);
    expect(drafts.keys, ['Ahmed', 'Maryam']);
    expect(drafts['Ahmed']!.map((m) => m.message.id), ['4', '1']);
    expect(
      pupilUpdateThreads(
        messages,
        MessageStatus.sent,
      )['Ahmed']!.single.message.id,
      '2',
    );
  });
}
