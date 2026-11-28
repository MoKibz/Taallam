part of 'models.dart';

final class StudentTask {
  StudentTask.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      studentId = row['student_id'] as String,
      kind = _enum(TaskKind.values, row['kind'] as String),
      fromWord = row['from_word'] as String,
      toWord = row['to_word'] as String,
      dueDate = _optionalDate(row['due_date'] as String?),
      status = _enum(TaskStatus.values, row['status'] as String),
      setBy = row['set_by'] as String,
      setInSession = row['set_in_session'] as String?,
      gradedInSession = row['graded_in_session'] as String?,
      selfReadAt = _optionalDate(row['self_read_at'] as String?),
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String studentId;
  final TaskKind kind;
  final String fromWord;
  final String toWord;
  final DateTime? dueDate;
  final TaskStatus status;
  final String setBy;
  final String? setInSession;
  final String? gradedInSession;
  final DateTime? selfReadAt;
  final DateTime createdAt;
}

final class StudentNote {
  StudentNote.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      studentId = row['student_id'] as String,
      authorId = row['author_id'] as String,
      kind = _enum(NoteKind.values, row['kind'] as String),
      body = row['body'] as String,
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String studentId;
  final String authorId;
  final NoteKind kind;
  final String body;
  final DateTime createdAt;
}

final class KnowItem {
  KnowItem.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      studentId = row['student_id'] as String,
      label = row['label'] as String,
      status = _enum(KnowledgeStatus.values, row['status'] as String),
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String studentId;
  final String label;
  final KnowledgeStatus status;
  final DateTime createdAt;
}

final class ParentMessage {
  ParentMessage.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      studentId = row['student_id'] as String,
      sessionId = row['session_id'] as String?,
      language = row['language'] as String,
      body = row['body'] as String,
      bodySimple = row['body_simple'] as String?,
      status = _enum(MessageStatus.values, row['status'] as String),
      contentOrigin = row['content_origin'] as String? ?? 'teacher',
      approvedBy = row['approved_by'] as String?,
      sentAt = _optionalDate(row['sent_at'] as String?),
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String studentId;
  final String? sessionId;
  final String language;
  final String body;
  final String? bodySimple;
  final MessageStatus status;
  final String contentOrigin;
  final String? approvedBy;
  final DateTime? sentAt;
  final DateTime createdAt;
}
