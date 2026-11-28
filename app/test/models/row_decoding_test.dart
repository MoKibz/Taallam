import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/models/models.dart';

void main() {
  const created = '2026-11-27T15:35:00+00:00';
  const row = {'id': 'row-id', 'created_at': created};
  const progress = {...row, 'student_id': 'student-id'};

  test('organisation and login models preserve types and optional links', () {
    final org = Organisation.fromJson({
      ...row,
      'kind': 'individual',
      'name': 'Example School',
      'country': 'GB',
      'languages': ['en', 'ur'],
      'tracks': ['reading', 'hifz'],
      'plan': 'free',
      'minutes_per_month': 180,
      'seats': 5,
    });
    expect(org.tracks, [LessonTrack.reading, LessonTrack.hifz]);
    expect(org.languages, ['en', 'ur']);
    final profile = Profile.fromJson({
      ...row,
      'full_name': 'Example Parent',
      'role': 'parent',
      'language': 'ur',
    });
    expect(profile.role, UserRole.parent);
    expect(profile.orgId, isNull);
    final student = Student.fromJson({
      ...row,
      'full_name': 'Example Learner',
      'track': 'both',
      'mushaf_layout': 'madani15',
    });
    expect(student.track, StudentTrack.both);
    expect(student.mushafLayout, MushafLayout.madani15);
    expect(student.profileId, isNull);
    expect(student.picture, 'car');
  });

  test('consent and assignment rows retain active and pending states', () {
    final guardian = Guardian.fromJson({...progress, 'parent_id': 'parent-id'});
    expect(guardian.consentAt, isNull);
    final assignment = Assignment.fromJson({
      ...progress,
      'org_id': 'org-id',
      'teacher_id': 'teacher-id',
      'started_at': created,
    });
    expect(assignment.endedAt, isNull);
    expect(assignment.startedAt, DateTime.utc(2026, 11, 27, 15, 35));
    final request = JoinRequest.fromJson({
      ...row,
      'parent_id': 'parent-id',
      'org_id': 'org-id',
      'student_name': 'Example Learner',
      'status': 'pending',
    });
    expect(request.status, RequestStatus.pending);
  });

  test(
    'session retains shared page, range and visibility before student joins',
    () {
      const sessionRow = {
        ...progress,
        'teacher_id': 'teacher-id',
        'org_id': 'org-id',
        'mode': 'online',
        'track': 'hifz',
        'started_at': created,
        'current_page': 2,
        'text_hidden': true,
        'from_word': '2:1:1',
        'to_word': '2:2:1',
      };
      final session = LessonSession.fromJson(sessionRow);
      expect(session.currentPage, 2);
      expect(session.textHidden, isTrue);
      expect(session.fromWord, '2:1:1');
      expect(session.toWord, '2:2:1');
      expect(session.joinedAt, isNull);
      expect(session.attendance, isNull);
      final joined = LessonSession.fromJson({
        ...sessionRow,
        'joined_at': created,
        'attendance': 'late',
      });
      expect(joined.attendance, Attendance.late);
      expect(joined.joinedAt, DateTime.parse(created));
    },
  );

  test('attendance correction can start with an unassigned attendance', () {
    final edit = AttendanceEdit.fromJson({
      ...progress,
      'session_id': 'session-id',
      'edited_by': 'teacher-id',
      'previous': null,
      'replacement': 'present',
    });
    expect(edit.previous, isNull);
    expect(edit.replacement, Attendance.present);
  });

  test('marks and tasks retain word IDs and database enum values', () {
    final mark = MistakeMark.fromJson({
      ...progress,
      'session_id': 'session-id',
      'word_id': '1:4:2',
      'type': 'wrong_word',
      'created_by': 'teacher-id',
    });
    expect(mark.wordId, '1:4:2');
    expect(mark.type, MistakeType.wrongWord);
    final task = StudentTask.fromJson({
      ...progress,
      'kind': 'sabak',
      'from_word': '1:4:1',
      'to_word': '1:4:2',
      'status': 'needs_repeat',
      'set_by': 'teacher-id',
      'due_date': '2026-11-29',
    });
    expect(task.status, TaskStatus.needsRepeat);
    expect(task.dueDate, DateTime(2026, 11, 29));
    expect(task.selfReadAt, isNull);
  });

  test('notes, knowledge and messages belong to the student', () {
    final note = StudentNote.fromJson({
      ...progress,
      'author_id': 'teacher-id',
      'kind': 'strength',
      'body': 'Steady pace.',
    });
    expect(note.studentId, 'student-id');
    final item = KnowItem.fromJson({
      ...progress,
      'label': 'Pauses',
      'status': 'dont_know',
    });
    expect(item.status, KnowledgeStatus.dontKnow);
    final message = ParentMessage.fromJson({
      ...progress,
      'session_id': 'session-id',
      'language': 'en',
      'body': 'Practised today.',
      'status': 'draft',
    });
    expect(message.status, MessageStatus.draft);
    expect(message.approvedBy, isNull);
    expect(message.sentAt, isNull);
  });
}
