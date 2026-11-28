// Simulator only. Start the local seeded Supabase, Edge Functions and LiveKit.
// Deny simulator microphone access with simctl privacy revoke microphone first.
// Run from app/: flutter test integration_test/lesson_demo_test.dart -d <simulator>
//   --dart-define-from-file=.env --dart-define=MADRASA_DEMO_SIMULATOR=true --reporter expanded
// Uses only fictional fixtures. Each run appends lessons and an approved English
// update. Run the documented local seed reset when all QA runs are finished.
// The native student joins the real room with no capture. A separate browser
// transport test exercises synthetic microphone and video. No physical media.
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:madrasa_platform/main_family.dart' as family;
import 'package:madrasa_platform/core/router.dart';
import 'package:madrasa_platform/core/shell/shell_row.dart';
import 'package:madrasa_platform/core/theme.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/lesson/call_panel.dart';
import 'package:madrasa_platform/lesson/lesson_launcher.dart';
import 'package:madrasa_platform/lesson/lesson_channel.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/parent/sent_update.dart';
import 'package:madrasa_platform/parent/review_update.dart';
import 'package:madrasa_platform/quran/recap.dart';
import 'package:madrasa_platform/auth/student_finished.dart';
import 'package:madrasa_platform/auth/student_home.dart';
import 'package:madrasa_platform/quran/quran_page.dart';
import 'package:madrasa_platform/register/register_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

const password = 'Madrasa-Demo-2026!';
const base = String.fromEnvironment('SUPABASE_URL');
const key = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> media(
  String action,
  String session, [
  Map<String, dynamic>? credentials,
]) async {
  final http = HttpClient();
  try {
    final request = await http.postUrl(
      Uri.parse('http://127.0.0.1:54332/$action'),
    );
    request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
    request.write(jsonEncode({'session': session, ...?credentials}));
    final response = await request.close().timeout(const Duration(seconds: 20));
    await response.drain<void>();
    if (response.statusCode != 200) {
      throw StateError('Synthetic teacher unavailable');
    }
  } finally {
    http.close(force: true);
  }
}

Finder get redMark => find.byKey(
  const ValueKey<(String, WordHighlight?)>(('86:4:6', WordHighlight.mistake)),
);

Finder get homeMenu => find.byTooltip('Options').evaluate().isEmpty
    ? find.byTooltip('More')
    : find.byTooltip('Options');

class DemoScreen {
  DemoScreen(this.t);
  final WidgetTester t;
  Future<void> until(
    bool Function() seen,
    String reason, {
    int seconds = 18,
  }) async {
    final w = Stopwatch()..start();
    while (!seen()) {
      if (w.elapsed > Duration(seconds: seconds)) fail('Timed out: $reason');
      await t.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> wait(Finder finder) => until(
    () => finder.evaluate().isNotEmpty,
    finder.describeMatch(Plurality.one),
  );
  Future<void> tap(Finder finder) async {
    await wait(finder);
    await t.ensureVisible(finder.first);
    await t.pump(const Duration(milliseconds: 100));
    await until(
      () => finder.first.hitTestable().evaluate().isNotEmpty,
      'unobscured ${finder.describeMatch(Plurality.one)}',
    );
    await t.tap(finder.first);
    await t.pump(const Duration(milliseconds: 350));
  }

  Future<void> showBeat() async {
    await t.pump(const Duration(milliseconds: 900));
  }

  Future<void> login(String name) async {
    final button = find.widgetWithText(FilledButton, 'Sign in');
    await wait(button);
    await t.enterText(find.byType(TextField).first, '$name@madrasa.test');
    await t.enterText(find.byType(TextField).at(1), password);
    await tap(button);
    await until(() => homeMenu.evaluate().isNotEmpty, 'signed in home');
    await showBeat();
  }

  Future<void> logout() async {
    await tap(homeMenu);
    await tap(find.text('Sign out'));
    await wait(find.widgetWithText(FilledButton, 'Sign in'));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'fictional family and teacher complete the live learning loop',
    (t) async {
      expect(
        Platform.isIOS && const bool.fromEnvironment('MADRASA_DEMO_SIMULATOR'),
        true,
        reason:
            'Run this target on the dedicated iOS simulator with MADRASA_DEMO_SIMULATOR=true.',
      );
      expect(
        {'localhost', '127.0.0.1', '::1'}.contains(Uri.parse(base).host),
        true,
      );
      final ui = DemoScreen(t);
      CallPanel.testStudentMicrophone =
          (_) async {}; // Connect normally; never open a sensor.
      addTearDown(() => CallPanel.testStudentMicrophone = null);
      await media('prepare', '');
      // Pin the simulator to manual audio so receiving video never activates host I/O.
      // ignore: experimental_member_use
      await lk.AudioManager.instance.setAudioSessionManagementMode(
        // ignore: experimental_member_use
        lk.AudioSessionManagementMode.manual,
      );
      family.main();
      await ui.until(
        () =>
            homeMenu.evaluate().isNotEmpty ||
            find.widgetWithText(FilledButton, 'Sign in').evaluate().isNotEmpty,
        'native entry',
      );
      if (Supabase.instance.client.auth.currentSession != null) {
        await ui.logout();
      }
      await ui.login('ahmed');
      final app = Supabase.instance.client;
      final teacher = SupabaseClient(base, key),
          guardian = SupabaseClient(base, key);
      addTearDown(() async {
        await teacher.dispose();
        await guardian.dispose();
      });
      await teacher.auth.signInWithPassword(
        email: 'amina@madrasa.test',
        password: password,
      );
      await guardian.auth.signInWithPassword(
        email: 'ahmed.parent@madrasa.test',
        password: password,
      );
      final pupils = (await teacher.from('students').select())
          .map(Student.fromJson)
          .toList();
      final ahmed = pupils.singleWhere((s) => s.fullName == 'Ahmed'),
          maryam = pupils.singleWhere((s) => s.fullName == 'Maryam');
      Future<LessonChannel> call(Student pupil, String track) async {
        final id = const Uuid().v4();
        final current = track == 'reading'
            ? ['86:1:1', '86:17:4']
            : ['90:11:1', '90:18:3'];
        await teacher.from('sessions').insert({
          'id': id,
          'student_id': pupil.id,
          'teacher_id': teacher.auth.currentUser!.id,
          'org_id': pupil.homeOrgId,
          'mode': 'online',
          'track': track,
          'current_page': track == 'reading' ? 591 : 594,
          'from_word': current[0],
          'to_word': current[1],
        });
        addTearDown(() async {
          final row = await teacher
              .from('sessions')
              .select('ended_at')
              .eq('id', id)
              .single();
          if (row['ended_at'] == null) {
            await teacher.functions.invoke(
              'end-session',
              body: {'session_id': id},
            );
          }
        });
        final channel = LessonChannel(teacher, id);
        addTearDown(channel.dispose);
        await channel.open();
        await ui.until(() => channel.subscribed, 'teacher private channel');
        final credentials =
            (await teacher.functions.invoke(
                  'livekit-token',
                  body: {'session_id': id},
                )).data
                as Map<String, dynamic>;
        addTearDown(() => media('close', id));
        await media('open', id, credentials);
        return channel;
      }

      Future<void> answer(LessonChannel channel) async {
        await ui.tap(find.widgetWithText(FilledButton, 'Answer'));
        await ui.wait(find.byType(QuranPage));
        await ui.until(
          () => find.text('Call connected').evaluate().isNotEmpty,
          'native student connected',
        );
        final row = await teacher
            .from('sessions')
            .select('joined_at')
            .eq('id', channel.id)
            .single();
        expect(row['joined_at'], isNotNull);
        await ui.wait(find.byType(lk.VideoTrackRenderer));
        await ui.showBeat();
      }

      // The student misses the session insert while the realtime socket is down.
      // The foreground fallback must still ring; the recovered socket handles marks.
      await ui.wait(find.byType(IncomingLessonBanner));
      await app.realtime.disconnect();
      final c = await call(ahmed, 'reading');
      await ui.wait(find.widgetWithText(FilledButton, 'Answer'));
      // Restore the same socket after this controlled transport interruption.
      // ignore: invalid_use_of_internal_member
      await app.realtime.connect();
      await answer(c);
      final parentToken = (await guardian.functions.invoke(
        'livekit-token',
        body: {'session_id': c.id},
      )).data;
      final claims = jsonDecode(
        utf8.decode(
          base64Url.decode(
            base64Url.normalize((parentToken['token'] as String).split('.')[1]),
          ),
        ),
      );
      expect(claims['video']['canPublish'], false);
      expect(claims['video']['canPublishData'], false);
      final parentRoom = lk.Room();
      await parentRoom.connect(parentToken['url'], parentToken['token']);
      expect(parentRoom.localParticipant!.trackPublications, isEmpty);
      expect(
        parentRoom.remoteParticipants.containsKey(app.auth.currentUser!.id),
        true,
      );
      final parentChannel = LessonChannel(guardian, c.id);
      await parentChannel.open();
      addTearDown(parentChannel.dispose);
      await c.setPage(594);
      await ui.wait(find.byKey(const ValueKey('quran-word-90:11:1')));
      await c.setPage(591);
      await ui.wait(find.byKey(const ValueKey('quran-word-86:4:6')));
      await c.setRange('86:3:1', '86:5:2');
      await ui.until(
        () =>
            t.widget<QuranPage>(find.byType(QuranPage)).highlights['86:3:1'] ==
                WordHighlight.start &&
            t.widget<QuranPage>(find.byType(QuranPage)).highlights['86:5:2'] ==
                WordHighlight.end,
        'shared range',
      );
      final target = find.byKey(const ValueKey('quran-word-86:4:6'));
      await t.ensureVisible(target);
      await t.pump(const Duration(milliseconds: 200));
      final mark = {
        'id': const Uuid().v4(),
        'word_id': '86:4:6',
        'type': 'tajweed',
        'note': null,
      };
      final latency = Stopwatch()..start();
      final save = c.addMark(mark);
      await ui.until(
        () => redMark.evaluate().isNotEmpty,
        'red box painted',
        seconds: 3,
      );
      final screen =
          Offset.zero & (t.view.physicalSize / t.view.devicePixelRatio);
      expect(screen.contains(t.getCenter(redMark.first)), true);
      expect(
        t.getRect(target).contains(t.getCenter(redMark.first)),
        true,
        reason: 'the correction wash aligns with its selected word',
      );
      latency.stop();
      debugPrint('NATIVE_PAINT_MS=${latency.elapsedMilliseconds}');
      expect(latency.elapsedMilliseconds, lessThan(1000));
      await save;
      await ui.showBeat();
      await ui.until(
        () => parentChannel.page.marks.containsKey(mark['id']),
        'guardian sees mark',
      );
      await c.removeMark(mark['id']!);
      await ui.until(
        () => redMark.evaluate().isEmpty,
        'mark removed from native reader',
      );
      await c.addMark({...mark, 'id': const Uuid().v4()});
      await ui.wait(redMark);
      await ui.showBeat();
      await t.tap(find.byType(CallPanel));
      await t.pump();
      await ui.tap(find.byKey(const ValueKey('lesson-leave')));
      await ui.tap(find.byKey(const ValueKey('call-continue-exit')));
      await ui.tap(find.byKey(const ValueKey('call-confirm-exit')));
      await ui.tap(find.text('Rejoin lesson'));
      await ui.wait(find.text('Call connected'));
      await ui.wait(find.byType(lk.VideoTrackRenderer));
      await ui.wait(redMark);
      await ui.until(
        () =>
            t.widget<QuranPage>(find.byType(QuranPage)).highlights['86:3:1'] ==
                WordHighlight.start &&
            t.widget<QuranPage>(find.byType(QuranPage)).highlights['86:5:2'] ==
                WordHighlight.end,
        'shared range',
      );
      await ui.showBeat();
      final tasks = await teacher
          .from('tasks')
          .select('id')
          .eq('student_id', ahmed.id)
          .eq('status', 'set')
          .eq('kind', 'reading');
      await c.end({
        'grades': [
          for (final task in tasks) {'task_id': task['id'], 'status': 'done'},
        ],
        'next_tasks': [
          {
            'kind': 'reading',
            'from_word': '86:1:1',
            'to_word': '86:17:4',
            'due_date': DateTime.now()
                .add(const Duration(days: 1))
                .toIso8601String()
                .split('T')
                .first,
          },
        ],
        'note': 'Practise the marked word.',
      });
      await parentRoom.disconnect();
      await parentRoom.dispose();
      await ui.wait(find.byType(StudentFinished));
      await ui.tap(find.text('Done').last);
      await ui.wait(find.byType(StudentHome));
      expect(
        await guardian
            .from('parent_messages')
            .select('id')
            .eq('session_id', c.id),
        isEmpty,
      );
      await ui.tap(find.text('Recap'));
      await ui.wait(find.byType(RecapLineArt));
      final recap = t.widget<PupilRecap>(find.byType(PupilRecap));
      final ahmedLines = await recap.load();
      expect(
        ahmedLines.any((line) => line.marks.containsKey('86:4:6')),
        isTrue,
      );
      await t.pageBack();
      await ui.wait(find.byType(StudentHome));
      await ui.showBeat();
      await ui.logout();
      await ui.login('maryam');
      await ui.wait(
        find.byWidgetPredicate(
          (w) =>
              w is StudentTaskCard &&
              {'90:11:1', '89:1:1', '91:1:1'}.contains(w.task?.fromWord),
        ),
      );
      await ui.tap(find.text('Recap'));
      await ui.wait(find.byType(PupilRecap));
      final maryamRecap = t.widget<PupilRecap>(find.byType(PupilRecap));
      expect(
        (await maryamRecap.load()).any(
          (line) => line.marks.containsKey('86:4:6'),
        ),
        isFalse,
      );
      await t.pageBack();
      await ui.wait(find.byType(StudentHome));
      await ui.showBeat();
      final hifz = await call(maryam, 'hifz');
      await answer(hifz);
      await ui.wait(find.byKey(const ValueKey('quran-word-90:11:1')));
      await hifz.setHidden(true);
      await ui.wait(find.text('Text hidden'));
      expect(find.byKey(const ValueKey('quran-word-90:11:1')), findsNothing);
      await ui.showBeat();
      await hifz.setHidden(false);
      await ui.wait(find.byKey(const ValueKey('quran-word-90:11:1')));
      await hifz.end({'grades': [], 'next_tasks': []});
      await ui.wait(find.byType(StudentFinished));
      await ui.tap(find.text('Done').last);
      await ui.wait(find.byType(StudentHome));
      await ui.logout();

      // Use the shipping teacher router and screens, sharing the existing local
      // backend initialization while keeping the simulator a single logged-in device.
      final router = makeRouter(false);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: madrasaTheme(),
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await ui.login('amina');
      await ui.wait(find.text('Needs you'));
      final needs = find.ancestor(
        // The repeated word is shown by its ayah, never its stored ID.
        of: find.textContaining('At-Tariq, ayah 4 ·'),
        matching: find.byType(ShellRow),
      );
      await ui.wait(needs);
      expect(t.widget<ShellRow>(needs.first).title, 'Ahmed');
      await t.ensureVisible(needs.first);
      await ui.showBeat();
      await ui.tap(find.byTooltip('More'));
      await ui.tap(find.text('Register').last);
      await ui.wait(find.byType(RegisterScreen));
      final row = await teacher
          .from('sessions')
          .select('started_at')
          .eq('id', c.id)
          .single();
      final lessonDate = DateTime.parse(row['started_at'] as String).toLocal();
      if (!DateUtils.isSameDay(lessonDate, DateTime.now())) {
        final registerContext = t.element(find.byType(RegisterScreen));
        await ui.tap(
          find.byTooltip(
            MaterialLocalizations.of(registerContext).previousPageTooltip,
          ),
        );
      }
      final card = find.byKey(ValueKey(c.id));
      await ui.wait(card);
      for (final replacement in ['Late', 'Present']) {
        await ui.tap(
          find.descendant(
            of: card,
            matching: find.widgetWithText(ChoiceChip, replacement),
          ),
        );
        await ui.until(
          () => find
              .descendant(
                of: card,
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is ChoiceChip &&
                      w.selected &&
                      (w.label as Text).data == replacement,
                ),
              )
              .evaluate()
              .isNotEmpty,
          'register correction',
        );
        await ui.showBeat();
      }
      expect(
        await teacher
            .from('attendance_edits')
            .select('id')
            .eq('session_id', c.id),
        hasLength(2),
      );
      await ui.tap(find.text('Updates').last);
      final draft = await teacher
          .from('parent_messages')
          .select('id')
          .eq('session_id', c.id)
          .single();
      await ui.tap(find.byKey(ValueKey<String>(draft['id'] as String)));
      await ui.wait(find.byType(ReviewUpdate));
      final editor = t.widget<ReviewUpdate>(find.byType(ReviewUpdate));
      expect(editor.initialBody, isEmpty);
      expect(editor.pupilName, ahmed.fullName);
      const full = 'Ahmed practised the marked line carefully in our lesson.';
      const simple = 'Please practise the marked line together.';
      await t.enterText(find.byType(TextField), full);
      await ui.tap(find.text('Simple version').first);
      await t.enterText(find.byType(TextField), simple);
      await ui.tap(find.text('Approve and send'));
      await ui.wait(find.text('Update sent'));
      final sent = await guardian
          .from('parent_messages')
          .select('status,language,body_simple,approved_by')
          .eq('session_id', c.id)
          .single();
      expect(sent['language'], 'en');
      expect(sent['approved_by'], teacher.auth.currentUser!.id);
      expect(sent['status'], 'sent');
      expect(sent['body_simple'], simple);
      await ui.logout();
      final familyRouter = makeRouter(true);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: madrasaTheme(),
            routerConfig: familyRouter,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await ui.login('ahmed.parent');
      await ui.wait(find.byType(SentUpdate));
      expect(
        t.widget<SentUpdate>(find.byType(SentUpdate)).message.sessionId,
        c.id,
      );
      await t.ensureVisible(find.byType(SentUpdate));
      await ui.showBeat();
      await ui.tap(find.text('Simple'));
      await ui.wait(
        find.descendant(
          of: find.byType(SentUpdate),
          matching: find.text(simple),
        ),
      );
      await ui.showBeat();
      debugPrint('DEMO_COMPLETE session=${c.id}');
      await ui.logout();
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
