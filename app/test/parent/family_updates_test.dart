import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/parent/review_update.dart';
import 'package:madrasa_platform/parent/parent_home.dart';
import 'package:madrasa_platform/parent/sent_update.dart';
import 'package:madrasa_platform/parent/update_templates.dart';

const stamp = '2026-11-27T12:00:00Z';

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

  testWidgets(
    'lesson feedback starts blank, names linked guardians and saves before explicit send',
    (tester) async {
      final saved = <UpdateText>[];
      final sent = <UpdateText>[];
      await tester.pumpWidget(app(const Scaffold(body: Text('Previous screen'))));

      Future<void> open({String body = '', String simple = ''}) async {
        tester.state<NavigatorState>(find.byType(Navigator)).push<void>(
          MaterialPageRoute(
            builder: (_) => ReviewUpdate(
              initialLanguage: 'en',
              initialBody: body,
              initialSimple: simple,
              pupilName: 'Ahmed',
              linkedGuardians: const ['Samira Noor', 'Yusuf Noor'],
              onSaveDraft: (language, text) async => saved.add(text),
              onApprove: (language, text) async => sent.add(text),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
      expect(find.textContaining('Ahmed'), findsOneWidget);
      expect(find.textContaining('Samira Noor'), findsOneWidget);
      expect(find.textContaining('Yusuf Noor'), findsOneWidget);
      expect(find.textContaining('Nothing is filled in for you'), findsOneWidget);
      expect(sent, isEmpty);
      await tester.tap(find.text('Save draft'));
      await tester.pumpAndSettle();
      expect(saved.single, (body: '', simple: ''));
      expect(sent, isEmpty);

      await open(body: 'My earlier note.', simple: 'My short note.');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'My earlier note.',
      );
      final send = find.widgetWithText(FilledButton, 'Approve and send');
      expect(tester.widget<FilledButton>(send).onPressed, isNotNull);
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'Reviewed feedback.');
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(saved.last.body, 'Reviewed feedback.');
      expect(sent.single.body, 'Reviewed feedback.');
    },
  );

  testWidgets('approval is unavailable when no consenting guardian is linked', (
    tester,
  ) async {
    await tester.pumpWidget(app(const Scaffold()));
    tester.state<NavigatorState>(find.byType(Navigator)).push<void>(
      MaterialPageRoute(
        builder: (_) => ReviewUpdate(
          initialLanguage: 'en',
          initialBody: '',
          initialSimple: '',
          pupilName: 'Ahmed',
          linkedGuardians: const [],
          onSaveDraft: (_, _) async {},
          onApprove: (_, _) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Teacher-written text.');
    await tester.pumpAndSettle();
    expect(find.textContaining('No linked parent or guardian'), findsNWidgets(2));
    expect(
      tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Approve and send'),
      ).onPressed,
      isNull,
    );
  });

  testWidgets(
    'Urdu allows one teacher-written version after language confirmation',
    (tester) async {
      UpdateText? delivered;
      await tester.pumpWidget(app(const Scaffold()));
      tester.state<NavigatorState>(find.byType(Navigator)).push<void>(
        MaterialPageRoute(
          builder: (_) => ReviewUpdate(
            initialLanguage: 'ur',
            initialBody: '',
            initialSimple: '',
            pupilName: 'Ahmed',
            linkedGuardians: const ['Samira Noor'],
            onSaveDraft: (_, _) async {},
            onApprove: (_, text) async => delivered = text,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
      expect(find.textContaining('No text is translated'), findsOneWidget);
      final approve = find.widgetWithText(FilledButton, 'Approve and send');
      expect(tester.widget<FilledButton>(approve).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'والدین کے لیے تحریر۔');
      await tester.pumpAndSettle();
      final confirm = find.byType(CheckboxListTile);
      expect(tester.widget<CheckboxListTile>(confirm).onChanged, isNotNull);
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      await tester.ensureVisible(approve);
      expect(tester.widget<FilledButton>(approve).onPressed, isNotNull);
      await tester.tap(approve);
      await tester.pumpAndSettle();
      expect(delivered, (body: 'والدین کے لیے تحریر۔', simple: ''));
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

  testWidgets('sent parent updates keep their authored wording and read aloud', (
    tester,
  ) async {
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
            message: message('sent', 'ur', (
              body: 'استاد کی لکھی ہوئی رائے۔',
              simple: 'مختصر رائے۔',
            )),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('استاد کی لکھی ہوئی رائے۔'), findsOneWidget);
    await tester.tap(find.text('Listen'));
    await tester.pumpAndSettle();
    expect(calls.where((call) => call.method == 'speak').single.arguments, 'استاد کی لکھی ہوئی رائے۔');
  });
}
