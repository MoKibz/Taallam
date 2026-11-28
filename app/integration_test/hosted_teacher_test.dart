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
/// app sandbox's temporary directory as madrasa-hosted-qa.json with an
/// invite field. It is consumed once, never compiled.
/// Run flutter test on macOS or an iOS simulator with DEMO_INVITATION=true and the public
/// SUPABASE_URL and SUPABASE_ANON_KEY supplied as build defines.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('DEMO_INVITATION');
  testWidgets(
    'Native demo opens all three dashboards and joins teacher Realtime',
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

      final entryDeadline = DateTime.now().add(const Duration(seconds: 20));
      while (find.text(l.teacher).evaluate().isEmpty &&
          find.text(l.demoInvitation).evaluate().isEmpty &&
          DateTime.now().isBefore(entryDeadline)) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      if (find.text(l.demoInvitation).evaluate().isNotEmpty) {
        await tester.enterText(
          find.byType(TextField),
          credentials['invite'] as String,
        );
        await tester.tap(find.widgetWithText(FilledButton, l.continueAction));
      }
      Future<void> choose(String name, String dashboard) async {
        await waitFor(find.text(name), 'Demo account chooser');
        await tester.tap(find.text(name));
        await waitFor(find.text(dashboard), 'Dashboard for $name');
      }

      await choose(l.student, l.homeGoOver);
      final db = Supabase.instance.client;
      final studentId = db.auth.currentUser!.id;
      await db.auth.signOut(scope: SignOutScope.local);
      await choose(l.parent, l.homeLastSix);
      expect(db.auth.currentUser!.id, isNot(studentId));
      await db.auth.signOut(scope: SignOutScope.local);
      await choose(l.teacher, l.twStudents);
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
      await waitFor(find.text(l.student), 'Test session signed out');
    },
    skip: !enabled || !(Platform.isMacOS || Platform.isIOS),
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
