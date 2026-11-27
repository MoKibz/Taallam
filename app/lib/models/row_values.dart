part of 'models.dart';

enum OrganisationKind { madrasa, individual }

enum Plan { free, paid }

enum UserRole { admin, teacher, student, parent }

enum StudentTrack { reading, hifz, both }

enum LessonTrack { reading, hifz }

enum MushafLayout { madani15, indopak15, indopak13 }

enum LessonMode { online, inPerson }

enum Attendance { present, late, absent }

enum MistakeType { tajweed, pronunciation, forgot, wrongWord, stop }

enum TaskKind { reading, sabak, sabqi, manzil }

enum TaskStatus { set, done, needsRepeat }

enum NoteKind { strength, weakness, general }

enum KnowledgeStatus { know, dontKnow }

enum MessageStatus { draft, approved, sent }

enum RequestStatus { pending, accepted, declined }

// Postgres enum labels use snake_case. Dart enum members use lowerCamelCase.
T _enum<T extends Enum>(List<T> values, String label) {
  final name = label.replaceAllMapped(
    RegExp(r'_([a-z])'),
    (match) => match[1]!.toUpperCase(),
  );
  return values.byName(name);
}

DateTime? _optionalDate(String? value) =>
    value == null ? null : DateTime.parse(value);
