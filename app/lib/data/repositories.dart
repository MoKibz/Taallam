import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../models/models.dart';

/// Reads use the signed-in user's client so database row policies apply.
class PlatformRepositories {
  const PlatformRepositories(this._client);

  final SupabaseClient _client;

  Future<Profile?> profileById(String id) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  Future<List<Organisation>> organisations() async {
    final rows = await _client.from('organisations').select().order('name');
    return rows.map(Organisation.fromJson).toList();
  }

  Future<List<Student>> studentsForTeacher(String teacherId) async {
    final rows = await _client
        .from('students')
        .select('*, assignments!inner(teacher_id,ended_at)')
        .eq('assignments.teacher_id', teacherId)
        .isFilter('assignments.ended_at', null)
        .order('full_name', ascending: true);
    return rows.map(Student.fromJson).toList();
  }

  Future<List<Guardian>> guardiansForStudent(String studentId) =>
      _forStudent('guardians', studentId, Guardian.fromJson);

  Future<List<Assignment>> assignmentsForStudent(String studentId) =>
      _forStudent('assignments', studentId, Assignment.fromJson);

  Future<List<LessonSession>> sessionsForStudent(String studentId) =>
      _forStudent(
        'sessions',
        studentId,
        LessonSession.fromJson,
        allPages: true,
      );

  Future<List<AttendanceEdit>> attendanceEditsForStudent(String studentId) =>
      _forStudent('attendance_edits', studentId, AttendanceEdit.fromJson);

  Future<List<MistakeMark>> marksForStudent(String studentId) =>
      _forStudent('marks', studentId, MistakeMark.fromJson, allPages: true);

  Future<List<StudentTask>> tasksForStudent(String studentId) =>
      _forStudent('tasks', studentId, StudentTask.fromJson);

  Future<List<StudentNote>> notesForStudent(String studentId) =>
      _forStudent('notes', studentId, StudentNote.fromJson);

  Future<List<KnowItem>> knowItemsForStudent(String studentId) =>
      _forStudent('know_items', studentId, KnowItem.fromJson);

  Future<List<ParentMessage>> messagesForStudent(String studentId) =>
      _forStudent('parent_messages', studentId, ParentMessage.fromJson);

  /// Each pupil's earliest appointment that has not become a call yet, from
  /// the start of today (local time) onwards. An appointment earlier today
  /// that has not started still counts as today's lesson. Row policy
  /// `visible_scheduled_lessons` lets the pupil, a parent and the teacher read
  /// these rows.
  Future<Map<String, DateTime>> nextLessons(
    List<String> studentIds, {
    DateTime? now,
  }) async {
    if (studentIds.isEmpty) return {};
    final clock = now ?? DateTime.now();
    final today = DateTime(clock.year, clock.month, clock.day);
    final rows = await _client
        .from('scheduled_lessons')
        .select('student_id,scheduled_at')
        .inFilter('student_id', studentIds)
        .isFilter('session_id', null)
        .gte('scheduled_at', today.toUtc().toIso8601String())
        .order('scheduled_at');
    final next = <String, DateTime>{};
    for (final row in rows) {
      next.putIfAbsent(
        row['student_id'] as String,
        () => DateTime.parse(row['scheduled_at'] as String),
      );
    }
    return next;
  }

  Future<List<JoinRequest>> requestsForParent(String parentId) async {
    final rows = await _client
        .from('join_requests')
        .select()
        .eq('parent_id', parentId)
        .order('created_at');
    return rows.map(JoinRequest.fromJson).toList();
  }

  Future<List<T>> _forStudent<T>(
    String table,
    String studentId,
    T Function(Map<String, dynamic>) decode, {
    bool allPages = false,
  }) async {
    if (allPages) {
      const batchSize = 500;
      final results = <T>[];
      for (var start = 0; ; start += batchSize) {
        final rows = await _client
            .from(table)
            .select()
            .eq('student_id', studentId)
            .order('created_at')
            .order('id')
            .range(start, start + batchSize - 1);
        results.addAll(rows.map(decode));
        if (rows.length < batchSize) return results;
      }
    }
    final rows = await _client
        .from(table)
        .select()
        .eq('student_id', studentId)
        .order('created_at');
    return rows.map(decode).toList();
  }
}
