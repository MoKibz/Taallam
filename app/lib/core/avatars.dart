import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';
import 'theme.dart';

String _name(AppLocalizations l, String picture) => switch (picture) {
  'rocket' => l.pictureRocket,
  'kite' => l.pictureKite,
  'boat' => l.pictureBoat,
  'ball' => l.pictureBall,
  'plane' => l.picturePlane,
  'bike' => l.pictureBike,
  _ => l.pictureCar,
};

class PupilAvatar extends StatelessWidget {
  const PupilAvatar({super.key, required this.student, this.size = 40});
  final Student student;
  final double size;
  @override
  Widget build(BuildContext context) =>
      _Picture(picture: student.picture, size: size);
}

class _Picture extends StatelessWidget {
  const _Picture({required this.picture, required this.size});
  final String picture;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipOval(
      child: Image.asset(
        'assets/pupil_photos/${pictureColors.containsKey(picture) ? picture : 'car'}.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    ),
  );
}

class TeacherAvatar extends StatelessWidget {
  const TeacherAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.photoUrl,
  });
  final String name;
  final String? photoUrl;
  final double size;
  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(photoUrl ?? '');
    final photo = url?.scheme == 'https' ? NetworkImage(photoUrl!) : null;
    return Semantics(
      label: name,
      image: true,
      child: CircleAvatar(
        radius: size / 2,
        foregroundImage: photo,
        onForegroundImageError: photo == null ? null : (_, _) {},
        backgroundColor: context.colors.surface2,
        child: Icon(
          LucideIcons.userRound,
          color: context.colors.ink3,
          size: size * .68,
        ),
      ),
    );
  }
}

class ParentAvatar extends StatelessWidget {
  const ParentAvatar({super.key, required this.name, this.size = 40});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final initials = [
      if (parts.isNotEmpty) parts.first.characters.first,
      if (parts.length > 1) parts.last.characters.first,
    ].join();
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: context.colors.secondSoft,
      foregroundColor: context.colors.ink,
      child: Text(initials, style: TextStyle(fontSize: size * .37)),
    );
  }
}

Future<bool> choosePupilPicture(BuildContext context, Student student) async {
  final l = AppLocalizations.of(context)!;
  final selected = await showMadrasaSheet<String>(
    context: context,
    useSafeArea: true,
    builder: (sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.choosePicture, style: Theme.of(sheet).textTheme.titleLarge),
          const SizedBox(height: 16),
          Flexible(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 12,
                children: [
                  for (final picture in pictureColors.keys)
                    Semantics(
                      selected: picture == student.picture,
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          MadrasaRadius.button,
                        ),
                        onTap: () => Navigator.pop(sheet, picture),
                        child: SizedBox(
                          width: 76,
                          child: Column(
                            children: [
                              _Picture(picture: picture, size: 48),
                              const SizedBox(height: 4),
                              Text(
                                _name(l, picture),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
  if (selected == null || selected == student.picture) return false;
  try {
    await Supabase.instance.client.rpc(
      'choose_pupil_picture',
      params: {'p_student': student.id, 'p_picture': selected},
    );
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.failedAction)));
    }
    return false;
  }
}
