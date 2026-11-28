import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/parent/review_update.dart';
import 'package:madrasa_platform/parent/parent_home.dart';
import 'package:madrasa_platform/parent/sent_update.dart';
import 'package:madrasa_platform/parent/update_templates.dart';
import 'package:madrasa_platform/quran/quran_data.dart';

const stamp = '2026-11-27T12:00:00Z';

UpdateFacts example({
  String? attendance = 'late',
  List<MistakeType> mistakes = const [
    MistakeType.tajweed,
    MistakeType.tajweed,
    MistakeType.stop,
  ],
}) => UpdateFacts(
  student: 'Ahmed',
  lesson: LessonSession.fromJson({
    'id': 'lesson',
    'student_id': 'pupil',
    'teacher_id': 'teacher',
    'org_id': 'org',
    'mode': 'in_person',
    'track': 'reading',
    'started_at': stamp,
    'created_at': stamp,
    'ended_at': stamp,
    'current_page': 591,
    'text_hidden': false,
    'attendance': attendance,
    'from_word': '86:1:1',
    'to_word': '86:10:3',
  }),
  mistakes: mistakes,
  homework: [
    StudentTask.fromJson({
      'id': 'task',
      'student_id': 'pupil',
      'kind': 'reading',
      'from_word': '86:1:1',
      'to_word': '86:17:4',
      'due_date': '2026-12-02',
      'set_by': 'teacher',
      'status': 'set',
      'created_at': stamp,
    }),
  ],
);

/// Half an hour after the lesson started, so the lesson was "today".
final soon = DateTime.parse(stamp).add(const Duration(minutes: 30));

ParentMessage message(String status, String language, UpdateText text) =>
    ParentMessage.fromJson({
      'id': 'update',
      'student_id': 'pupil',
      'session_id': 'lesson',
      'language': language,
      'body': text.body,
      'body_simple': text.simple,
      'status': status,
      'sent_at': status == 'sent' ? stamp : null,
      'created_at': stamp,
    });

Widget app(Widget home) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeDateFormatting);

  test(
    'English reads as a few short sentences from the lesson facts',
    () async {
      await QuranData.load();
      final late = example().render('en', now: soon);
      expect(
        late.body,
        'Ahmed came late today and read At-Tariq, ayahs 1–10. '
        '3 mistakes to go over, mostly tajweed. '
        'Next reading: At-Tariq, ayahs 1–17, by Wed 2 Dec.',
      );
      expect(
        late.simple,
        'Ahmed came late.\n'
        'Read At-Tariq, ayahs 1–10.\n'
        '3 mistakes to go over.\n'
        'Next: At-Tariq, ayahs 1–17.\n'
        'By Wed 2 Dec.',
      );

      final present = example(
        attendance: 'present',
        mistakes: [MistakeType.tajweed, MistakeType.stop],
      ).render('en', now: soon);
      expect(
        present.body,
        'Ahmed read At-Tariq, ayahs 1–10 today. '
        '2 mistakes to go over, mostly tajweed and where to stop and start. '
        'Next reading: At-Tariq, ayahs 1–17, by Wed 2 Dec.',
      );
      expect(present.simple, startsWith('Ahmed came today.\n'));

      final one = example(
        attendance: 'present',
        mistakes: [MistakeType.pronunciation],
      ).render('en', now: soon);
      expect(one.body, contains('One mistake to go over: pronunciation.'));
      expect(one.simple, contains('1 mistake to go over.'));
    },
  );

  test('English handles no mistakes, absence and a later review day', () async {
    await QuranData.load();
    final clean = example(
      attendance: 'present',
      mistakes: const [],
    ).render('en', now: soon);
    expect(
      clean.body,
      'Ahmed read At-Tariq, ayahs 1–10 today. No mistakes were marked. '
      'Next reading: At-Tariq, ayahs 1–17, by Wed 2 Dec.',
    );
    expect(clean.simple, contains('No mistakes.'));

    final absent = example(
      attendance: 'absent',
      mistakes: const [],
    ).render('en', now: soon);
    expect(
      absent.body,
      'Ahmed missed the lesson today. '
      'Next reading: At-Tariq, ayahs 1–17, by Wed 2 Dec.',
    );
    expect(
      absent.simple,
      'Ahmed missed the lesson.\n'
      'Next: At-Tariq, ayahs 1–17.\n'
      'By Wed 2 Dec.',
    );

    final later = example(
      attendance: 'present',
      mistakes: const [],
    ).render('en', now: DateTime.parse(stamp).add(const Duration(days: 2)));
    final day = DateFormat(
      'EEE d MMM',
      'en',
    ).format(DateTime.parse(stamp).toLocal());
    expect(later.body, startsWith('Ahmed read At-Tariq, ayahs 1–10 on $day.'));
  });

  test(
    'Urdu and Arabic keep their fixed lines without IDs or ISO dates',
    () async {
      await QuranData.load();
        for (final lang in ['ur', 'ar']) {
        final l = lookupAppLocalizations(Locale(lang));
        final text = example().render(lang);
        expect(text.body, contains('At-Tariq'));
        expect(text.body, contains(l.familyHeading('Ahmed')));
        expect(text.body, contains(l.familyLate));
        expect(text.body, contains(l.familyCommon(l.tajweed)));
        expect(text.simple, contains(l.familySimpleMarks(3)));
        expect(text.simple, isNot(contains(l.familyCommon(l.tajweed))));
        expect(text.body, isNot(contains(l.familyPresent)));
        for (final version in [text.body, text.simple]) {
          expect(version, isNot(contains('86:')));
          expect(version, isNot(contains('2026-12-02')));
        }
      }
    },
  );

  testWidgets(
    'unchecked Urdu preview requires editing both versions and affirmative review',
    (tester) async {
      String? deliveredLanguage;
      UpdateText? delivered;
      await tester.pumpWidget(app(const Scaffold()));
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push<bool>(
            MaterialPageRoute(
              builder: (_) => ReviewUpdate(
                requestedLanguage: 'ur',
                facts: example(),
                onApprove: (language, text) async {
                  deliveredLanguage = language;
                  delivered = text;
                },
              ),
            ),
          );
      await tester.pumpAndSettle();
      expect(find.textContaining('The family prefers Urdu'), findsOneWidget);
      final approve = find.ancestor(
        of: find.text('Approve'),
        matching: find.byType(FilledButton),
      );
      FilledButton button() => tester.widget<FilledButton>(approve);
      expect(button().onPressed, isNotNull);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Urdu').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Preview only'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).textDirection,
        TextDirection.rtl,
      );
      expect(button().onPressed, isNull);
      const body = 'احمد کے سبق میں تین غلطیوں پر نشان لگائے گئے۔';
      const simple = 'احمد کے سبق میں تین غلطیاں تھیں۔';
      await tester.enterText(find.byType(TextField), body);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(button().onPressed, isNull);
      await tester.enterText(find.byType(TextField), simple);
      await tester.pumpAndSettle();
      expect(delivered, isNull);
      final review = find.byType(CheckboxListTile);
      expect(tester.widget<CheckboxListTile>(review).onChanged, isNotNull);
      await tester.ensureVisible(review);
      await tester.tap(review);
      await tester.pumpAndSettle();
      expect(button().onPressed, isNotNull);
      await tester.ensureVisible(approve);
      await tester.tap(approve);
      await tester.pumpAndSettle();
      expect(deliveredLanguage, 'ur');
      expect(delivered, (body: body, simple: simple));

      final calls = <MethodCall>[];
      const channel = MethodChannel('flutter_tts');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return call.method == 'getLanguages' ? ['en-GB', 'ur-PK'] : 1;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        app(
          Scaffold(
            body: SentUpdate(
              message: message('sent', deliveredLanguage!, delivered!),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(body), findsOneWidget);
      await tester.tap(find.text('Simple'));
      await tester.pumpAndSettle();
      expect(find.text(simple), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text(simple))),
        TextDirection.rtl,
      );
      await tester.tap(find.text('Listen'));
      await tester.pumpAndSettle();
      expect(
        calls.where((c) => c.method == 'setLanguage').single.arguments,
        'ur-PK',
      );
      expect(calls.where((c) => c.method == 'speak').single.arguments, simple);
    },
  );

  testWidgets(
    'last six lessons show their session modes, dates and attendance in a phone row',
    (tester) async {
      final sessions = [
        for (var i = 0; i < 6; i++)
          LessonSession.fromJson({
            'id': 'lesson-$i',
            'student_id': 'child',
            'teacher_id': 'teacher',
            'org_id': 'org',
            'mode': i.isEven ? 'in_person' : 'online',
            'track': 'reading',
            'current_page': 1,
            'text_hidden': false,
            'attendance': i.isEven ? 'present' : 'late',
            'created_at': '2026-11-21T12:00:00Z',
            'started_at': DateTime.utc(2026, 11, 21 + i).toIso8601String(),
          }),
      ];
      await tester.pumpWidget(
        app(
          Scaffold(
            body: SizedBox(width: 312, child: LessonDays(lessons: sessions)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(LucideIcons.mosque), findsNWidgets(3));
      expect(find.byIcon(LucideIcons.phone), findsNWidgets(3));
      final days = tester
          .widgetList<Tooltip>(find.byType(Tooltip))
          .map((t) => t.message!)
          .toList();
      expect(days.first, contains('In person'));
      expect(days.last, contains('Late'));
      final y = tester.getCenter(find.byIcon(LucideIcons.mosque).first).dy;
      expect(tester.getCenter(find.byIcon(LucideIcons.phone).last).dy, y);
    },
  );
  testWidgets('the parent widget never displays an unsent message', (
    tester,
  ) async {
    for (final state in ['draft', 'approved']) {
      await tester.pumpWidget(
        app(
          Scaffold(
            body: SentUpdate(
              message: message(state, 'en', (
                body: 'Private draft',
                simple: 'Short draft',
              )),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Private draft'), findsNothing);
      expect(find.text('Listen'), findsNothing);
    }
  });
}
