import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../profile/profile_labels.dart';
import 'repositories.dart';

/// The pupil's next appointment, or null when none is booked.
final nextLessonProvider = FutureProvider.autoDispose.family<DateTime?, String>(
  (ref, studentId) async {
    final next = await PlatformRepositories(
      Supabase.instance.client,
    ).nextLessons([studentId]);
    return next[studentId];
  },
);

/// "Today · 17:30" for an appointment today, otherwise "Wed 2 Dec · 17:30".
String lessonTimeLabel(BuildContext context, DateTime at) =>
    DateUtils.isSameDay(at.toLocal(), DateTime.now())
    ? '${MaterialLocalizations.of(context).currentDateLabel} · '
          '${localTime(context, at)}'
    : localDayTime(context, at);
