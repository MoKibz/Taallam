import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

Future<MushafLayout> preferredReadingEdition(
  String studentId,
  MushafLayout fallback,
) async {
  try {
    final row = await Supabase.instance.client
        .from('students')
        .select('mushaf_layout')
        .eq('id', studentId)
        .single()
        .timeout(const Duration(seconds: 3));
    return MushafLayout.values.firstWhere(
      (layout) => layout.name == row['mushaf_layout'],
      orElse: () => fallback,
    );
  } on Exception {
    // The edition in the loaded pupil record also works for offline reading.
    return fallback;
  }
}

Future<void> saveReadingEdition(String studentId, MushafLayout layout) async {
  await Supabase.instance.client.rpc(
    'set_pupil_reading_edition',
    params: {'p_student': studentId, 'p_layout': layout.name},
  );
}
