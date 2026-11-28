import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../profile/profile_labels.dart';

Future<void> correctLessonAttendance(
  SupabaseClient client,
  LessonSession lesson,
  Attendance replacement,
) async {
  await client.rpc(
    'correct_attendance',
    params: {
      'p_session': lesson.id,
      'p_previous': lesson.attendance?.name,
      'p_replacement': replacement.name,
    },
  );
}

class AttendanceSelector extends StatelessWidget {
  const AttendanceSelector({super.key, required this.value, this.onChanged});
  final Attendance? value;
  final ValueChanged<Attendance>? onChanged;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    if (onChanged == null) return Text(attendanceLabel(labels, value));
    return DropdownButton<Attendance>(
      value: value,
      isExpanded: true,
      hint: Text(labels.unknownAttendance, overflow: TextOverflow.ellipsis),
      items: [
        for (final option in Attendance.values)
          DropdownMenuItem(
            value: option,
            child: Text(attendanceLabel(labels, option)),
          ),
      ],
      onChanged: (option) {
        if (option != null && option != value) onChanged!(option);
      },
    );
  }
}
