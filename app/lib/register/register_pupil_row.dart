import 'package:flutter/material.dart';
import '../core/avatars.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../profile/profile_labels.dart';

class RegisterPupilRow extends StatelessWidget {
  const RegisterPupilRow({
    super.key,
    required this.pupil,
    required this.detail,
    required this.attendance,
    required this.onProfile,
    this.onAttendance,
  });
  final Student pupil;
  final String detail;
  final Attendance? attendance;
  final VoidCallback onProfile;
  final ValueChanged<Attendance>? onAttendance;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final identity = ListTile(
      contentPadding: EdgeInsets.zero,
      leading: PupilAvatar(student: pupil),
      title: Text(pupil.fullName),
      subtitle: Text(detail),
      onTap: onProfile,
    );
    final selector = onAttendance == null
        ? Text(attendanceLabel(l, attendance))
        : DropdownButton<Attendance>(
            key: ValueKey('attendance-${pupil.id}'),
            value: attendance,
            isExpanded: true,
            hint: Text(l.unknownAttendance, overflow: TextOverflow.ellipsis),
            items: [
              for (final v in Attendance.values)
                DropdownMenuItem(value: v, child: Text(attendanceLabel(l, v))),
            ],
            onChanged: (v) {
              if (v != null && v != attendance) onAttendance!(v);
            },
          );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 460 &&
            MediaQuery.textScalerOf(context).scale(16) < 24) {
          return Row(
            children: [
              Expanded(child: identity),
              const SizedBox(width: 12),
              SizedBox(width: 170, child: selector),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [identity, selector],
        );
      },
    );
  }
}
