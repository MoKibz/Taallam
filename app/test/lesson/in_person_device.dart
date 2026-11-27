// Native integration check for the local resettable stack.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/lesson/call_panel.dart';
import 'package:madrasa_platform/lesson/lesson_screen.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('teacher marks a printed word and wraps up an in-person lesson', (
    tester,
  ) async {
    const url = String.fromEnvironment('SUPABASE_URL'),
        key = String.fromEnvironment('SUPABASE_ANON_KEY');
    expect(
      {'localhost', '127.0.0.1', '::1'}.contains(Uri.parse(url).host),
      true,
    );
    await Supabase.initialize(url: url, publishableKey: key);
    final db = Supabase.instance.client;
    await db.auth.signInWithPassword(
      email: 'amina@madrasa.test',
      password: 'Madrasa-Demo-2026!',
    );
    final pupil = Student.fromJson(
      await db.from('students').select().eq('full_name', 'Zayd').single(),
    );
    final open = await db
        .from('tasks')
        .select('id,from_word,to_word')
        .eq('student_id', pupil.id)
        .eq('status', 'set');
    expect(open, isNotEmpty);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: LessonLauncher(student: pupil)),
      ),
    );
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    Future<void> tap(Finder finder) async {
      await waitFor(finder);
      await tester.ensureVisible(finder.first);
      await tester.pumpAndSettle();
      await tester.tap(finder.first);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Start in-person lesson'));
    await waitFor(find.text('In-person lesson'));
    expect(find.byType(CallPanel), findsNothing);
    await tap(find.byKey(ValueKey('quran-word-${open.first['from_word']}')));
    await tap(find.text('Tajweed'));
    await tap(find.text('Save mark'));
    final session = await db
        .from('sessions')
        .select('id')
        .eq('student_id', pupil.id)
        .eq('mode', 'in_person')
        .isFilter('ended_at', null)
        .single();
    final id = session['id'] as String;
    final mark = await db
        .from('marks')
        .select('word_id,type')
        .eq('session_id', id)
        .single();
    expect(mark, {'word_id': open.first['from_word'], 'type': 'tajweed'});
    await tap(find.text('Wrap up'));
    final ungraded = find.byWidgetPredicate(
      (widget) =>
          widget is ChoiceChip &&
          !widget.selected &&
          widget.label is Text &&
          (widget.label as Text).data == 'Done',
    );
    for (var i = 0; i < open.length; i++) {
      await tap(ungraded.first);
    }
    await tap(find.text('End lesson'));
    await waitFor(find.text('Start in-person lesson'));
    final ended = await db
        .from('sessions')
        .select('ended_at,attendance,joined_at')
        .eq('id', id)
        .single();
    expect(ended['ended_at'], isNotNull);
    expect(ended['attendance'], 'present');
    expect(ended['joined_at'], isNull);
    expect(
      (await db
          .from('parent_messages')
          .select('status')
          .eq('session_id', id)
          .single())['status'],
      'draft',
    );
    expect(
      await db.from('tasks').select('id').eq('set_in_session', id),
      hasLength(1),
    );
  });
}
