import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:madrasa_platform/core/app.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Opt-in native test. The operator creates a mode-0600 JSON file in the
/// app sandbox's temporary directory as madrasa-hosted-qa.json with string
/// fields invite, email and password. It is consumed once, never compiled.
/// Run flutter test on macOS with DEMO_INVITATION=true and the public
/// SUPABASE_URL and SUPABASE_ANON_KEY supplied as build defines.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('DEMO_INVITATION');
  testWidgets(
    'Hosted teacher redeems invitation, signs in and joins Realtime',
    (tester) async {
      final uri = Uri.parse(const String.fromEnvironment('SUPABASE_URL'));
      expect(uri.scheme, 'https');
      expect(uri.host, 'madrasa.khubaib.me');
      final fixture = File(
        '${Directory.systemTemp.path}/madrasa-hosted-qa.json',
      );
      final credentials =
          jsonDecode(await fixture.readAsString()) as Map<String, dynamic>;
      await fixture.delete();
      final l = lookupAppLocalizations(const Locale('en'));
      await launchMadrasa(family: false);

      Future<void> waitFor(Finder target, String label) async {
        final until = DateTime.now().add(const Duration(seconds: 35));
        while (target.evaluate().isEmpty && DateTime.now().isBefore(until)) {
          await tester.pump(const Duration(milliseconds: 150));
        }
        expect(target, findsAtLeast(1), reason: label);
      }

      await waitFor(find.text(l.demoInvitation), 'Native invitation form');
      await tester.enterText(
        find.byType(TextField),
        credentials['invite'] as String,
      );
      await tester.tap(find.widgetWithText(FilledButton, l.continueAction));
      await waitFor(find.byType(MaterialApp), 'App shell');
      final limit = DateTime.now().add(const Duration(seconds: 25));
      while (find.text(l.demoInvitation).evaluate().isNotEmpty &&
          DateTime.now().isBefore(limit)) {
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          find.text(l.demoInviteError),
          findsNothing,
          reason: 'Origin refused the native invitation exchange',
        );
      }
      expect(find.text(l.demoInvitation), findsNothing);
      final db = Supabase.instance.client;
      if (db.auth.currentSession != null) {
        await db.auth.signOut(scope: SignOutScope.local);
      }
      await waitFor(
        find.widgetWithText(FilledButton, l.signIn),
        'Hosted sign-in form',
      );
      final inputs = find.byType(TextField);
      await tester.enterText(inputs.at(0), credentials['email'] as String);
      await tester.enterText(inputs.at(1), credentials['password'] as String);
      await tester.tap(find.widgetWithText(FilledButton, l.signIn));
      await waitFor(find.text(l.twStudents), 'Authenticated teacher workspace');
      await tester.tap(find.text(l.twStudents).first);
      await tester.pumpAndSettle();
      for (final name in ['Ahmed', 'Maryam', 'Zayd']) {
        await waitFor(find.text(name), 'Seed pupil visible');
      }
      expect(db.auth.currentUser?.id, isNotEmpty);
      final channel = db.channel(
        'hosted-teacher-qa-${DateTime.now().microsecondsSinceEpoch}',
      );
      final joined = Completer<void>();
      final replication = Completer<void>();
      try {
        channel
            .onSystemEvents((event) {
              if (event is Map &&
                  event['extension'] == 'postgres_changes' &&
                  event['status'] == 'ok' &&
                  !replication.isCompleted) {
                replication.complete();
              }
            })
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'parent_messages',
              callback: (_) {},
            )
            .subscribe((status, error) {
              if (joined.isCompleted) return;
              if (status == RealtimeSubscribeStatus.subscribed) {
                joined.complete();
              } else if (status == RealtimeSubscribeStatus.channelError ||
                  status == RealtimeSubscribeStatus.timedOut) {
                final diagnostic = error.toString().toLowerCase();
                final labels = [
                  '401',
                  '403',
                  '404',
                  '500',
                  '502',
                  '503',
                  'unauthorized',
                  'forbidden',
                  'transport',
                  'websocket',
                  'replication',
                  'tenant',
                  'jwt',
                  'timeout',
                  'not subscribed',
                  'mismatch',
                  'closed',
                ].where(diagnostic.contains).join(', ');
                joined.completeError(
                  StateError(
                    'Authenticated Realtime join failed: ${status.name} (${error.runtimeType}, $labels)',
                  ),
                );
              }
            });
        await Future.wait([
          joined.future,
          replication.future,
        ], eagerError: true).timeout(const Duration(seconds: 20));
      } finally {
        await db.removeChannel(channel);
        await db.auth.signOut(scope: SignOutScope.local);
      }
      await waitFor(
        find.widgetWithText(FilledButton, l.signIn),
        'Test session signed out',
      );
    },
    skip: !enabled || !Platform.isMacOS,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
