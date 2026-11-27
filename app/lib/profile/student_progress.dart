import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import '../data/repositories.dart';
import '../models/models.dart';

class StudentProgress {
  StudentProgress(
    this.sessions,
    this.marks,
    this.tasks,
    this.notes,
    this.knowledge,
    this.repeatedWords,
    this.repeatedTypes,
    this.contacts,
  );

  final List<LessonSession> sessions;
  final List<MistakeMark> marks;
  final List<StudentTask> tasks;
  final List<StudentNote> notes;
  final List<KnowItem> knowledge;
  final Map<String, int> repeatedWords;
  final List<Map<String, dynamic>> repeatedTypes, contacts;

  List<String> get lastLessonWords {
    final lesson = sessions.where((s) => s.endedAt != null).firstOrNull;
    return marks
        .where((m) => m.sessionId == lesson?.id)
        .map((m) => m.wordId)
        .toSet()
        .toList()
      ..sort(compareWordIds);
  }

  static Future<StudentProgress> load(
    SupabaseClient client,
    String student,
  ) async {
    final repo = PlatformRepositories(client);
    final (
      sessions,
      marks,
      tasks,
      notes,
      knowledge,
      words,
      types,
      contacts,
    ) = await (
      repo.sessionsForStudent(student),
      repo.marksForStudent(student),
      repo.tasksForStudent(student),
      repo.notesForStudent(student),
      repo.knowItemsForStudent(student),
      client
          .from('repeated_words')
          .select()
          .eq('student_id', student)
          .order('session_count', ascending: false),
      client.from('repeated_types').select().eq('student_id', student),
      client.rpc<List<Map<String, dynamic>>>(
        'student_contacts',
        params: {'p_student': student},
      ),
    ).wait;
    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    tasks.sort(
      (a, b) => (a.dueDate ?? a.createdAt).compareTo(b.dueDate ?? b.createdAt),
    );
    return StudentProgress(
      sessions,
      marks,
      tasks,
      notes,
      knowledge,
      {
        for (final row in words)
          row['word_id'] as String: row['session_count'] as int,
      },
      types,
      contacts,
    );
  }
}

int compareWordIds(String a, String b) {
  final left = a.split(':').map(int.parse).toList();
  final right = b.split(':').map(int.parse).toList();
  for (var i = 0; i < 3; i++) {
    final difference = left[i].compareTo(right[i]);
    if (difference != 0) return difference;
  }
  return 0;
}
