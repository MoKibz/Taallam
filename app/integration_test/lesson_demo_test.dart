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
import 'package:madrasa_platform/core/theme.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/lesson/call_panel.dart';
import 'package:madrasa_platform/lesson/lesson_launcher.dart';
import 'package:madrasa_platform/lesson/lesson_channel.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/parent/sent_update.dart';
import 'package:madrasa_platform/parent/review_update.dart';
import 'package:madrasa_platform/parent/family_updates.dart';
import 'package:madrasa_platform/profile/profile_screen.dart';
import 'package:madrasa_platform/quran/quran_page.dart';
import 'package:madrasa_platform/register/needs_help_section.dart';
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

Finder get redMark => find.byWidgetPredicate(
  (w) =>
      w is DecoratedBox &&
      w.decoration is BoxDecoration &&
      (w.decoration as BoxDecoration).border is Border &&
      ((w.decoration as BoxDecoration).border as Border).top.color ==
          const Color(0xffc51d27),
);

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
    await wait(find.text('Sign out'));
    await showBeat();
  }

  Future<void> logout() async {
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
            find.text('Sign out').evaluate().isNotEmpty ||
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
            ? ['1:1:1', '1:7:3']
            : ['112:1:1', '112:4:5'];
        await teacher.from('sessions').insert({
          'id': id,
          'student_id': pupil.id,
          'teacher_id': teacher.auth.currentUser!.id,
          'org_id': pupil.homeOrgId,
          'mode': 'online',
          'track': track,
          'current_page': track == 'reading' ? 1 : 604,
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
      await c.setPage(604);
      await ui.wait(find.byKey(const ValueKey('quran-word-112:1:1')));
      await c.setPage(1);
      await ui.wait(find.byKey(const ValueKey('quran-word-1:4:2')));
      await c.setRange('1:3:1', '1:5:2');
      await ui.wait(find.text('1:3:1 to 1:5:2'));
      final target = find.byKey(const ValueKey('quran-word-1:4:2'));
      await t.ensureVisible(target);
      await t.pump(const Duration(milliseconds: 200));
      final mark = {
        'id': const Uuid().v4(),
        'word_id': '1:4:2',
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
        reason: 'red box surrounds the selected word',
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
      await ui.tap(find.byTooltip('Back'));
      await ui.tap(find.text('Rejoin lesson'));
      await ui.wait(find.text('Call connected'));
      await ui.wait(find.byType(lk.VideoTrackRenderer));
      await ui.wait(redMark);
      await ui.wait(find.text('1:3:1 to 1:5:2'));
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
            'from_word': '1:1:1',
            'to_word': '1:7:3',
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
      await ui.wait(find.text('Learning record'));
      expect(
        await guardian
            .from('parent_messages')
            .select('id')
            .eq('session_id', c.id),
        isEmpty,
      );
      await ui.tap(find.text('Progress'));
      await ui.wait(find.textContaining('1:4:2'));
      await ui.showBeat();
      await ui.tap(find.byTooltip('Back'));
      await ui.logout();
      await ui.login('maryam');
      await ui.tap(find.text('Progress'));
      await ui.wait(find.byType(ProfileScreen));
      await ui.wait(find.textContaining('113:1:1'));
      expect(find.textContaining('1:4:2'), findsNothing);
      await ui.showBeat();
      await ui.tap(find.byTooltip('Back'));
      final hifz = await call(maryam, 'hifz');
      await answer(hifz);
      await ui.wait(find.byKey(const ValueKey('quran-word-112:1:1')));
      await hifz.setHidden(true);
      await ui.wait(find.text('Text hidden'));
      expect(find.byKey(const ValueKey('quran-word-112:1:1')), findsNothing);
      await ui.showBeat();
      await hifz.setHidden(false);
      await ui.wait(find.byKey(const ValueKey('quran-word-112:1:1')));
      await hifz.end({'grades': [], 'next_tasks': []});
      await ui.wait(find.text('Learning record'));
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
      await ui.tap(
        find.byWidgetPredicate(
          (w) =>
              w is ListTile &&
              w.title is Text &&
              (w.title as Text).data == 'Ahmed' &&
              w.leading is CircleAvatar,
        ),
      );
      await ui.wait(
        find.byWidgetPredicate(
          (w) => w is FamilyUpdates && w.student.id == ahmed.id,
        ),
      );

      final needs = find.byType(NeedsHelpSection);
      await ui.wait(needs);
      await t.ensureVisible(needs);
      await t.pump(const Duration(milliseconds: 250));
      await ui.wait(
        find.descendant(of: needs, matching: find.textContaining('1:4:2')),
      );
      expect(
        t
            .widget<ListTile>(
              find.descendant(of: needs, matching: find.byType(ListTile)).first,
            )
            .title,
        isA<Text>().having((x) => x.data, 'top pupil', 'Ahmed'),
      );
      await ui.showBeat();
      await ui.tap(find.text('Register'));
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
      await ui.tap(find.byTooltip('Back'));
      final draft = await teacher
          .from('parent_messages')
          .select('id')
          .eq('session_id', c.id)
          .single();
      await ui.wait(
        find.byWidgetPredicate(
          (w) => w is FamilyUpdates && w.student.id == ahmed.id,
        ),
      );
      await ui.tap(find.byKey(ValueKey<String>(draft['id'] as String)));
      await ui.wait(find.byType(ReviewUpdate));
      expect(
        t.widget<ReviewUpdate>(find.byType(ReviewUpdate)).facts.lesson.id,
        c.id,
      );
      await ui.tap(find.text('Simple version'));
      await ui.showBeat();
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
      expect(sent['body_simple'], isNotEmpty);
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
      await ui.tap(find.text('Simple version'));
      await ui.wait(
        find.descendant(
          of: find.byType(SentUpdate),
          matching: find.text(
            (sent['body_simple'] as String)
                .split('\n')
                .firstWhere((line) => line.contains('1')),
          ),
        ),
      );
      await ui.showBeat();
      debugPrint('DEMO_COMPLETE session=${c.id}');
      await ui.logout();
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
