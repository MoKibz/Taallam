import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/parent/leave_screen.dart';

class _Store extends EnrolmentStore {
  String status = 'active';
  bool stopped = false;
  final actions = <String>[];
  static const ref = 'fictional-reference';
  static const requested = '2026-11-28T12:00:00Z';

  @override
  Future<List<Map<String, dynamic>>> enrolment(String studentId) async => [
    {
      'id': ref,
      'status': status,
      'safety_stopped_at': stopped ? requested : null,
      'requested_at': status == 'leave_requested' ? requested : null,
      'organisations': {'name': 'Fictional madrasa'},
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> pending() async =>
      status == 'leave_requested'
      ? [
          {'enrolment_id': ref, 'requested_at': requested},
        ]
      : [];

  @override
  Future<void> stop(String id) async {
    actions.add('stop:$id');
    stopped = true;
  }

  @override
  Future<void> request(String id) async {
    actions.add('request:$id');
    status = 'leave_requested';
  }

  @override
  Future<void> confirm(String id) async {
    actions.add('confirm:$id');
    status = 'closed';
  }
}

void main() {
  Future<void> open(WidgetTester t, Widget home) async {
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String text) async {
    final finder = find.text(text).last;
    await t.ensureVisible(finder);
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  testWidgets(
    'Stopping lessons leaves enrolment open; departure needs confirmation',
    (t) async {
      final store = _Store();
      await open(
        t,
        ParentLeaveScreen(
          studentId: 'fictional-pupil',
          studentName: 'Ahmed',
          browsePage: (_) =>
              const Scaffold(body: Text('Selected pupil marketplace')),
          store: store,
        ),
      );
      await tap(t, 'Stop lessons now');
      await t.tap(find.byType(AlertDialog).descendantButton('Cancel'));
      await t.pumpAndSettle();
      expect(store.actions, isEmpty);
      await tap(t, 'Stop lessons now');
      await tap(t, 'Stop lessons now');
      expect(store.actions, ['stop:fictional-pupil']);
      expect(find.text('Currently enrolled'), findsOneWidget);
      expect(
        find.text('Lessons stopped. Teaching access has ended.'),
        findsOneWidget,
      );
      await tap(t, 'Request to leave');
      await tap(t, 'Request to leave');
      expect(store.actions, [
        'stop:fictional-pupil',
        'request:fictional-pupil',
      ]);
      expect(find.text('Awaiting departure confirmation'), findsOneWidget);
      expect(find.text(_Store.ref), findsOneWidget);
      expect(find.text('Confirm departure'), findsNothing);
      store.status = 'closed';
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
      expect(find.text('Departure confirmed'), findsOneWidget);
      expect(find.text('Stop lessons now'), findsNothing);
      await tap(t, 'Find a madrasa');
      expect(find.text('Selected pupil marketplace'), findsOneWidget);
    },
  );
  testWidgets(
    'Teacher sees the opaque request and confirms only after a second tap',
    (t) async {
      final store = _Store()..status = 'leave_requested';
      await open(t, PendingLeavesScreen(store: store));
      expect(find.text(_Store.ref), findsOneWidget);
      expect(find.text('Ahmed'), findsNothing);
      await tap(t, 'Confirm departure');
      expect(store.actions, isEmpty);
      await tap(t, 'Confirm departure');
      expect(store.actions, ['confirm:${_Store.ref}']);
      expect(find.text('No departures awaiting confirmation.'), findsOneWidget);
    },
  );
}

extension on Finder {
  Finder descendantButton(String label) =>
      find.descendant(of: this, matching: find.text(label));
}
