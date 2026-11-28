part of 'models.dart';

final class Organisation {
  Organisation.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      name = row['name'] as String,
      kind = _enum(OrganisationKind.values, row['kind'] as String),
      country = row['country'] as String,
      languages = List<String>.unmodifiable(row['languages'] as List),
      tracks = List.unmodifiable(
        (row['tracks'] as List).cast<String>().map(
          (v) => _enum(LessonTrack.values, v),
        ),
      ),
      plan = _enum(Plan.values, row['plan'] as String),
      minutesPerMonth = row['minutes_per_month'] as int,
      seats = row['seats'] as int,
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String name;
  final OrganisationKind kind;
  final String country;
  final List<String> languages;
  final List<LessonTrack> tracks;
  final Plan plan;
  final int minutesPerMonth;
  final int seats;
  final DateTime createdAt;
}

final class Profile {
  Profile.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      fullName = row['full_name'] as String,
      role = _enum(UserRole.values, row['role'] as String),
      language = row['language'] as String,
      orgId = row['org_id'] as String?,
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String fullName;
  final UserRole role;
  final String language;
  final String? orgId;
  final DateTime createdAt;
}

final class Student {
  Student.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      profileId = row['profile_id'] as String?,
      picture = row['picture'] as String? ?? 'car',
      fullName = row['full_name'] as String,
      track = _enum(StudentTrack.values, row['track'] as String),
      mushafLayout = _enum(MushafLayout.values, row['mushaf_layout'] as String),
      homeOrgId = row['home_org_id'] as String?,
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String? profileId;
  final String picture;
  final String fullName;
  final StudentTrack track;
  final MushafLayout mushafLayout;
  final String? homeOrgId;
  final DateTime createdAt;
}

final class Guardian {
  Guardian.fromJson(Map<String, dynamic> row)
    : studentId = row['student_id'] as String,
      parentId = row['parent_id'] as String,
      consentAt = _optionalDate(row['consent_at'] as String?),
      createdAt = DateTime.parse(row['created_at'] as String);

  final String studentId;
  final String parentId;
  final DateTime? consentAt;
  final DateTime createdAt;
}

final class Assignment {
  Assignment.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      studentId = row['student_id'] as String,
      teacherId = row['teacher_id'] as String,
      orgId = row['org_id'] as String,
      startedAt = DateTime.parse(row['started_at'] as String),
      endedAt = _optionalDate(row['ended_at'] as String?),
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String studentId;
  final String teacherId;
  final String orgId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final DateTime createdAt;
}

final class JoinRequest {
  JoinRequest.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      parentId = row['parent_id'] as String,
      orgId = row['org_id'] as String,
      studentName = row['student_name'] as String,
      status = _enum(RequestStatus.values, row['status'] as String),
      createdAt = DateTime.parse(row['created_at'] as String);

  final String id;
  final String parentId;
  final String orgId;
  final String studentName;
  final RequestStatus status;
  final DateTime createdAt;
}
