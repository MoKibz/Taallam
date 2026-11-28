part of 'models.dart';

final class LessonSession {
  LessonSession.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      studentId = row['student_id'] as String,
      teacherId = row['teacher_id'] as String,
      orgId = row['org_id'] as String,
      mode = _enum(LessonMode.values, row['mode'] as String),
      track = _enum(LessonTrack.values, row['track'] as String),
      startedAt = DateTime.parse(row['started_at'] as String),
      joinedAt = _optionalDate(row['joined_at'] as String?),
      endedAt = _optionalDate(row['ended_at'] as String?),
      currentPage = row['current_page'] as int,
      mushafLayout = _enum(
        MushafLayout.values,
        row['mushaf_layout'] as String? ?? 'madani15',
      ),
      textHidden = row['text_hidden'] as bool,
      fromWord = row['from_word'] as String?,
      toWord = row['to_word'] as String?,
      homeworkCompletedAt = _optionalDate(
        row['homework_completed_at'] as String?,
      ),
      homeworkInstruction = row['homework_instruction'] as String?,
      attendance = row['attendance'] == null
          ? null
          : _enum(Attendance.values, row['attendance'] as String),
      attendanceEditedBy = row['attendance_edited_by'] as String?,
      attendanceEditedAt = _optionalDate(
        row['attendance_edited_at'] as String?,
      ),
      recordingPath = row['recording_path'] as String?,
      recordingExpiresAt = _optionalDate(
        row['recording_expires_at'] as String?,
      ),
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String studentId;
  final String teacherId;
  final String orgId;
  final LessonMode mode;
  final LessonTrack track;
  final DateTime startedAt;
  final DateTime? joinedAt;
  final DateTime? endedAt;
  final int currentPage;
  final MushafLayout mushafLayout;
  final bool textHidden;
  final DateTime? homeworkCompletedAt;
  final String? homeworkInstruction;
  final String? fromWord;
  final String? toWord;
  final Attendance? attendance;
  final String? attendanceEditedBy;
  final DateTime? attendanceEditedAt;
  final String? recordingPath;
  final DateTime? recordingExpiresAt;
  final DateTime createdAt;
}

final class MistakeMark {
  MistakeMark.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      studentId = row['student_id'] as String,
      sessionId = row['session_id'] as String,
      wordId = row['word_id'] as String,
      annotationId = (row['annotation_id'] ?? row['id']) as String,
      wordIndex = (row['annotation_word_index'] ?? 0) as int,
      type = _enum(MistakeType.values, row['type'] as String),
      note = row['note'] as String?,
      createdBy = row['created_by'] as String,
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String studentId;
  final String sessionId;
  final String wordId;
  final String annotationId;
  final int wordIndex;
  final MistakeType type;
  final String? note;
  final String createdBy;
  final DateTime createdAt;
}

final class AttendanceEdit {
  AttendanceEdit.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      sessionId = row['session_id'] as String,
      studentId = row['student_id'] as String,
      editedBy = row['edited_by'] as String,
      previous = row['previous'] == null
          ? null
          : _enum(Attendance.values, row['previous'] as String),
      replacement = _enum(Attendance.values, row['replacement'] as String),
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String sessionId;
  final String studentId;
  final String editedBy;
  final Attendance? previous;
  final Attendance replacement;
  final DateTime createdAt;
}
