import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:madrasa_platform/auth/family_signup.dart';
import 'package:madrasa_platform/auth/invitation_link.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const code = '101112131415161718191a1b1c1d1e1f';
Map<String, dynamic> draft({
  int version = 1,
  String name = '',
  String pupil = 'Fictional pupil',
}) => {
  'status': 'draft',
  'draft_id': 'draft-a',
  'version': version,
  'student_name': pupil,
  'guardian_name': name,
  'guardian_phone': null,
  'track': 'hifz',
  'language': 'en',
};

Future<void> show(
  WidgetTester t,
  SignupRpc rpc, {
  String initialCode = '',
}) async {
  await t.binding.setSurfaceSize(const Size(768, 1200));
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: FamilySignup(
        rpc: rpc,
        initialCode: initialCode,
        onComplete: () {},
        onSignOut: () async {},
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test(
    'Hosted family and staff links select the app and preserve its mount path',
    () {
      final base = Uri.parse('https://demo.example/app/?view=teacher#/old');
      final family = invitationLink(code, staff: false, webPage: base);
      expect(family, 'https://demo.example/app/?view=family#/invite/$code');
      expect(
        invitationLink(code, staff: true, webPage: base),
        'https://demo.example/app/?view=teacher#/invite/$code',
      );
      final showcase = Uri.https('madrasa.khubaib.me', '/app/');
      final shared = invitationLink(code, staff: false, webPage: showcase);
      expect(shared, 'https://madrasa.khubaib.me/family/#/invite/$code');
      expect(initialInvitationRoute(shared), '/invite/$code');
      expect(
        invitationLink(code, staff: true, webPage: showcase),
        contains('/app/?view=teacher'),
      );
      for (final url in [
        family,
        invitationLink(code, staff: false),
        invitationLink(code, staff: true),
        code,
      ]) {
        expect(invitationCode(url), code);
      }
      expect(initialInvitationRoute(family), '/invite/$code');
      expect(
        initialInvitationRoute('madrasafamily:///invite/$code'),
        '/invite/$code',
      );
      expect(
        initialInvitationRoute(
          'https://demo.example/app/?view=family#/signin?invite=$code',
        ),
        '/signin?invite=$code',
      );
      expect(
        initialInvitationRoute(
          'https://demo.example/app/?view=family#/invite/incorrect',
        ),
        isNull,
      );
      final landing = Uri.parse(Uri.parse(family).fragment);
      final signIn = authRedirect(landing, signedIn: false)!;
      expect(authRedirect(Uri.parse(signIn), signedIn: false), isNull);
      expect(authRedirect(Uri.parse(signIn), signedIn: true), '/invite/$code');
      expect(
        authRedirect(Uri.parse('/signin?invite=other'), signedIn: true),
        '/',
      );
    },
  );

  testWidgets(
    'Cold invitation survives reloading sign-in, then opens its guardian draft',
    (t) async {
      final signedIn = ValueNotifier(false);
      String? openedCode;
      GoRouter routerAt(String location) => GoRouter(
        initialLocation: location,
        refreshListenable: signedIn,
        redirect: (_, state) =>
            authRedirect(state.uri, signedIn: signedIn.value),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('Home')),
          GoRoute(
            path: '/signin',
            builder: (_, _) => FilledButton(
              onPressed: () => signedIn.value = true,
              child: const Text('Sign in'),
            ),
          ),
          GoRoute(
            path: '/invite/:code',
            builder: (_, state) => FamilySignup(
              initialCode: state.pathParameters['code']!,
              rpc: (name, params) async {
                openedCode = params['p_code'] as String;
                return draft();
              },
              onComplete: () {},
              onSignOut: () async {},
            ),
          ),
        ],
      );
      Future<void> mount(GoRouter router) async {
        await t.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
        await t.pumpAndSettle();
      }

      final first = routerAt('/invite/$code');
      await mount(first);
      expect(openedCode, isNull);
      final url = first.routeInformationProvider.value.uri.toString();
      expect(url, '/signin?invite=$code');
      await t.pumpWidget(const SizedBox());
      first.dispose();
      final reloaded = routerAt(url);
      await mount(reloaded);
      await t.tap(find.text('Sign in'));
      await t.pumpAndSettle();
      expect(openedCode, code);
      expect(find.text('Fictional pupil'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      reloaded.dispose();
      signedIn.dispose();
    },
  );

  testWidgets(
    'Save partially, resume with no code and finish only with consent',
    (t) async {
      final calls = <String>[];
      var saved = draft();
      Future<dynamic> rpc(String name, Map<String, dynamic> p) async {
        calls.add(name);
        switch (name) {
          case 'family_signup_open':
            return saved;
          case 'family_signup_save':
            expect(p['p_version'], saved['version']);
            expect(p['p_draft'], 'draft-a');
            expect(p.containsKey('p_consent'), isFalse);
            saved = draft(
              version: (saved['version'] as int) + 1,
              name: p['p_guardian_name'],
              pupil: p['p_student_name'],
            );
            return saved;
          case 'family_signup_finish':
            expect(p, {
              'p_draft': 'draft-a',
              'p_version': 3,
              'p_consent': true,
            });
            return {'status': 'completed'};
        }
      }

      await show(t, rpc, initialCode: code);
      expect(find.text('Fictional pupil'), findsOneWidget);
      expect(find.textContaining('Hifz'), findsOneWidget);
      await t.enterText(find.byType(TextField).at(0), 'Changed pupil');
      await t.pump();
      await t.tap(find.text('Save progress'));
      await t.pumpAndSettle();
      expect(
        find.text('Progress saved. You can return later.'),
        findsOneWidget,
      );
      await t.pumpWidget(const SizedBox());
      await show(t, (name, p) {
        if (name == 'family_signup_open') expect(p, isEmpty);
        return rpc(name, p);
      });
      expect(find.text('Changed pupil'), findsOneWidget);
      await t.enterText(find.byType(TextField).at(1), 'Fictional guardian');
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Complete signup'),
            )
            .onPressed,
        isNull,
      );
      await t.ensureVisible(find.byType(Checkbox));
      await t.tap(find.byType(Checkbox));
      await t.pump();
      await t.ensureVisible(find.text('Complete signup'));
      await t.tap(find.text('Complete signup'));
      await t.pumpAndSettle();
      expect(calls, [
        'family_signup_open',
        'family_signup_save',
        'family_signup_open',
        'family_signup_save',
        'family_signup_finish',
      ]);
      expect(find.text('Signup complete'), findsOneWidget);
      expect(find.text('Changed pupil'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    },
  );

  testWidgets(
    'Reopen a conflict before writing and clear personal fields on expiry',
    (t) async {
      var opens = 0, saves = 0;
      await show(t, (name, p) async {
        if (name == 'family_signup_open') {
          return draft(
            version: ++opens,
            name: opens == 1 ? 'First guardian' : 'Revised guardian',
          );
        }
        if (++saves == 1) {
          throw const PostgrestException(message: 'Draft changed; reopen it');
        }
        throw const PostgrestException(message: 'Invitation unavailable');
      });
      await t.enterText(find.byType(TextField).at(0), 'Another pupil');
      await t.pump();
      await t.tap(find.text('Save progress'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Reopen saved form'));
      await t.tap(find.text('Reopen saved form'));
      await t.pumpAndSettle();
      expect(find.text('Revised guardian'), findsOneWidget);
      await t.enterText(find.byType(TextField).at(0), 'Edited pupil');
      await t.pump();
      await t.tap(find.text('Save progress'));
      await t.pumpAndSettle();
      expect(find.text('Revised guardian'), findsNothing);
      expect(find.text('Edited pupil'), findsNothing);
      expect(find.text('Sign out'), findsOneWidget);
    },
  );

  testWidgets('A lost finish response can retry the same draft version', (
    t,
  ) async {
    final finishes = <Map<String, dynamic>>[];
    await show(t, (name, params) async {
      if (name == 'family_signup_open') {
        return draft(name: 'Known guardian', version: 4);
      }
      expect(name, 'family_signup_finish');
      finishes.add(params);
      if (finishes.length == 1) throw Exception('connection lost');
      return {'status': 'completed'};
    });
    await t.tap(find.byType(Checkbox));
    await t.pump();
    await t.tap(find.text('Complete signup'));
    await t.pumpAndSettle();
    expect(find.text('Known guardian'), findsOneWidget);
    await t.tap(find.text('Complete signup'));
    await t.pumpAndSettle();
    expect(finishes.length, 2);
    expect(finishes.first, finishes.last);
    expect(find.text('Signup complete'), findsOneWidget);
  });

  testWidgets('An already used family invitation shows only the receipt', (
    t,
  ) async {
    await show(t, (name, p) async {
      expect(name, 'family_signup_open');
      expect(p, {'p_code': code});
      return {'status': 'completed'};
    }, initialCode: code);
    expect(find.text('Signup complete'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(Checkbox), findsNothing);
  });
}
