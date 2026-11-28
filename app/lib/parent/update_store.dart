import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../quran/quran_data.dart';
import 'update_templates.dart';

class FamilyMessage {
  FamilyMessage.fromJson(Map<String, dynamic> row)
    : message = ParentMessage.fromJson(row),
      requestedLanguage =
          row['requested_language'] as String? ?? row['language'] as String;
  final ParentMessage message;
  final String requestedLanguage;
}

class FamilyUpdateStore {
  const FamilyUpdateStore(this.db);
  final SupabaseClient db;

  Stream<List<FamilyMessage>> messages(String studentId) => db
      .from('parent_messages')
      .stream(primaryKey: ['id'])
      .eq('student_id', studentId)
      .order('created_at', ascending: false)
      .map((rows) => rows.map(FamilyMessage.fromJson).toList());

  Future<({LessonSession? lesson, int seconds})> summary(
    String studentId,
  ) async {
    final (rows, seconds) = await (
      db
          .from('sessions')
          .select()
          .eq('student_id', studentId)
          .not('ended_at', 'is', null)
          .order('ended_at', ascending: false)
          .limit(1),
      db.rpc<int>('weekly_read_seconds', params: {'p_student': studentId}),
    ).wait;
    return (
      lesson: rows.isEmpty ? null : LessonSession.fromJson(rows.first),
      seconds: seconds,
    );
  }

  Future<UpdateFacts> facts(Student student, String sessionId) async {
    final (row, marks, tasks, _) = await (
      db
          .from('sessions')
          .select()
          .eq('student_id', student.id)
          .eq('id', sessionId)
          .single(),
      db
          .from('marks')
          .select()
          .eq('student_id', student.id)
          .eq('session_id', sessionId),
      db
          .from('tasks')
          .select()
          .eq('student_id', student.id)
          .eq('set_in_session', sessionId)
          .order('created_at'),
      QuranData.load(),
    ).wait;
    return UpdateFacts(
      student: student.fullName,
      lesson: LessonSession.fromJson(row),
      mistakes: marks.map((m) => MistakeMark.fromJson(m).type).toList(),
      homework: tasks.map(StudentTask.fromJson).toList(),
    );
  }

  Future<void> saveManual(
    String id,
    String pupil,
    String language,
    String body,
  ) async {
    await db.rpc(
      'save_manual_parent_update',
      params: {
        'p_message': id,
        'p_student': pupil,
        'p_language': language,
        'p_body': body,
        'p_simple': body,
      },
    );
  }

  Future<void> discard(String id) async {
    await db.rpc('discard_parent_update', params: {'p_message': id});
  }

  Future<void> send(String messageId, String language, UpdateText text) async {
    await db.rpc(
      'send_parent_update',
      params: {
        'p_message': messageId,
        'p_language': language,
        'p_body': text.body,
        'p_simple': text.simple,
      },
    );
  }
}
