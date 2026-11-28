import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';
import 'theme.dart';

const _symbols = {
  'car': Icons.directions_car_outlined,
  'rocket': Icons.rocket_launch_outlined,
  'boat': Icons.sailing_outlined,
  'ball': Icons.sports_soccer_outlined,
  'plane': Icons.flight_outlined,
  'bike': Icons.directions_bike_outlined,
};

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
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: pictureColors[picture] ?? pictureColors['car'],
      ),
      child: picture == 'kite'
          ? CustomPaint(size: Size.square(size * .62), painter: const _Kite())
          : Icon(
              _symbols[picture] ?? _symbols['car'],
              size: size * .60,
              color: pictureStroke,
            ),
    ),
  );
}

class _Kite extends CustomPainter {
  const _Kite();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final pen = Paint()
      ..color = pictureStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final kite = Path()
      ..moveTo(12, 2)
      ..lineTo(19, 9)
      ..lineTo(12, 17)
      ..lineTo(5, 9)
      ..close()
      ..moveTo(5, 9)
      ..lineTo(19, 9)
      ..moveTo(12, 2)
      ..lineTo(12, 17)
      ..cubicTo(12, 20, 17, 18, 15, 22);
    canvas.drawPath(kite, pen);
  }

  @override
  bool shouldRepaint(_Kite oldDelegate) => false;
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
        child: Icon(Icons.person, color: context.colors.ink3, size: size * .68),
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
  final selected = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: MadrasaMotion.sheet,
      reverseDuration: MadrasaMotion.standard,
    ),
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
    if (context.mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.failedAction)));
    return false;
  }
}
