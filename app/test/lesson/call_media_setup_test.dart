import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/lesson/call_issue.dart';
import 'package:madrasa_platform/models/models.dart';

void main() {
  test('family roles only request the media their role can publish', () {
    expect(lessonMediaSteps(UserRole.parent, teacherCamera: true), isEmpty);
    expect(lessonMediaSteps(UserRole.student, teacherCamera: true), [
      CallIssue.lessonJoin,
      CallIssue.microphone,
    ]);
    expect(lessonMediaSteps(UserRole.teacher, teacherCamera: false), [
      CallIssue.microphone,
    ]);
  });

  test(
    'failed teacher mic allows camera and retry leaves camera alone',
    () async {
      final setup = CallMediaSetup();
      final attempted = <CallIssue>[];
      final errors = <CallIssue>[];
      var micAllowed = false;
      Future<void> attempt(CallIssue stage) => setup.run(
        stage,
        () async {
          attempted.add(stage);
          if (stage == CallIssue.microphone && !micAllowed) {
            throw StateError('Microphone unavailable');
          }
        },
        active: () => true,
        onError: (stage, _) => errors.add(stage),
      );

      for (final stage in lessonMediaSteps(
        UserRole.teacher,
        teacherCamera: true,
      )) {
        await attempt(stage);
      }
      expect(attempted, [CallIssue.microphone, CallIssue.camera]);
      expect(setup.pending, {CallIssue.microphone});
      micAllowed = true;
      await attempt(setup.pending.single);
      expect(setup.pending, isEmpty);
      expect(attempted, [
        CallIssue.microphone,
        CallIssue.camera,
        CallIssue.microphone,
      ]);
      expect(errors, [CallIssue.microphone]);
    },
  );

  test('an old room cannot report a failure after it closes', () async {
    final setup = CallMediaSetup();
    final capture = Completer<void>();
    var active = true;
    final future = setup.run(
      CallIssue.camera,
      () => capture.future,
      active: () => active,
      onError: (_, _) => fail('stale notification'),
    );
    active = false;
    capture.completeError(StateError('Room ended'));
    await future;
    expect(setup.pending, isEmpty);
  });
}
