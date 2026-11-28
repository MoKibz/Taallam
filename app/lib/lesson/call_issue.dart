import '../models/models.dart';

enum CallIssue { token, network, microphone, camera, lessonJoin, disconnected }

/// Capture and attendance can fail independently after the room connects.
/// Retry only the operation the user selected, keeping successful tracks alive.
class CallMediaSetup {
  final Set<CallIssue> pending = {};

  Future<void> run(
    CallIssue issue,
    Future<void> Function() operation, {
    required bool Function() active,
    required void Function(CallIssue, Object) onError,
  }) async {
    if (!active()) return;
    try {
      await operation();
      if (active()) pending.remove(issue);
    } catch (error) {
      if (active()) {
        pending.add(issue);
        onError(issue, error);
      }
    }
  }
}

List<CallIssue> lessonMediaSteps(
  UserRole role, {
  required bool teacherCamera,
}) => switch (role) {
  UserRole.student => [CallIssue.lessonJoin, CallIssue.microphone],
  UserRole.teacher => [
    CallIssue.microphone,
    if (teacherCamera) CallIssue.camera,
  ],
  UserRole.admin || UserRole.parent => [],
};
