import 'dart:async';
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

  static const tables = ['parent_messages', 'manual_parent_messages'];

  Future<List<FamilyMessage>> allFor(List<String> pupils) async {
    final rows = await Future.wait([
      for (final table in tables) _rows(table, pupils),
    ]);
    return _timeline(rows);
  }

  Future<List<Map<String, dynamic>>> _rows(
    String table,
    List<String> pupils,
  ) async {
    try {
      return await db.from(table).select().inFilter('student_id', pupils);
    } on PostgrestException catch (error) {
      if (table == tables.last && _missingManualTable(error)) return [];
      rethrow;
    }
  }

  Stream<List<FamilyMessage>> messages(String studentId) =>
      mergeMessageStreams([
        for (final table in tables)
          db.from(table).stream(primaryKey: ['id']).eq('student_id', studentId),
      ]);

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

bool _missingManualTable(Object error) =>
    error is PostgrestException &&
    (error.code == 'PGRST205' || error.code == '42P01');

List<FamilyMessage> _timeline(Iterable<List<Map<String, dynamic>>> sources) {
  final rows = [
    for (final source in sources)
      for (final row in source) FamilyMessage.fromJson(row),
  ];
  rows.sort((a, b) {
    final byTime = b.message.createdAt.compareTo(a.message.createdAt);
    return byTime != 0 ? byTime : b.message.id.compareTo(a.message.id);
  });
  return rows;
}

Stream<List<FamilyMessage>> mergeMessageStreams(
  List<Stream<List<Map<String, dynamic>>>> sources,
) {
  final latest = List<List<Map<String, dynamic>>?>.filled(sources.length, null);
  final subs = <StreamSubscription<List<Map<String, dynamic>>>>[];
  late final StreamController<List<FamilyMessage>> out;
  var finished = 0;
  void accept(int i, List<Map<String, dynamic>> rows) {
    latest[i] = rows;
    if (latest.every((rows) => rows != null) && !out.isClosed) {
      out.add(_timeline(latest.whereType<List<Map<String, dynamic>>>()));
    }
  }

  out = StreamController<List<FamilyMessage>>(
    onListen: () {
      for (final entry in sources.indexed) {
        final (index, source) = entry;
        subs.add(
          source.listen(
            (rows) => accept(index, rows),
            onError: (Object error, StackTrace trace) {
              if (index == 1 && _missingManualTable(error)) {
                accept(index, []);
              } else {
                out.addError(error, trace);
              }
            },
            onDone: () {
              if (++finished == sources.length) out.close();
            },
          ),
        );
      }
    },
    onPause: () {
      for (final sub in subs) {
        sub.pause();
      }
    },
    onResume: () {
      for (final sub in subs) {
        sub.resume();
      }
    },
    onCancel: () async {
      await Future.wait(subs.map((sub) => sub.cancel()));
    },
  );
  return out.stream;
}
