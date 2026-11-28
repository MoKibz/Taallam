import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// Supabase already depends on http; this fake transport is test-only.
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:http/testing.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/marketplace/marketplace_screen.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final school = {
  'org_id': 'o1',
  'kind': 'madrasa',
  'name': 'Fictional school',
  'country': 'GB',
  'languages': ['en'],
  'tracks': ['reading'],
  'description': 'Small classes',
  'rate_minor': 2500,
  'currency': 'GBP',
};

void main() {
  testWidgets(
    'Enrolled family can browse, cannot join, and creating a pupil requires consent',
    (tester) async {
      final calls = <String>[];
      final client = SupabaseClient(
        'https://example.test',
        'test',
        httpClient: MockClient((request) async {
          calls.add(request.url.path);
          final result = switch (request.url.path) {
            '/rest/v1/students' => [
              {'id': 'p1', 'full_name': 'Fictional pupil'},
            ],
            '/rest/v1/enrolments' => [
              {
                'id': 'e1',
                'student_id': 'p1',
                'org_id': 'o1',
                'status': 'active',
              },
            ],
            '/rest/v1/rpc/browse_provider_profiles' => [school],
            '/rest/v1/rpc/provider_profile_reviews' ||
            '/rest/v1/rpc/record_provider_view' ||
            '/rest/v1/assignments' => <dynamic>[],
            '/rest/v1/rpc/my_marketplace_requests' => <dynamic>[],
            _ => throw StateError('Unexpected ${request.url.path}'),
          };
          return http.Response(
            jsonEncode(result),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      client.auth.stopAutoRefresh();
      await tester.binding.setSurfaceSize(const Size(600, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MarketplaceScreen(role: UserRole.parent, client: client),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fictional school'));
      await tester.pumpAndSettle();
      expect(find.text('Small classes'), findsOneWidget);
      expect(
        find.textContaining('Complete the current enrolment'),
        findsOneWidget,
      );
      expect(find.textContaining('Request a place for'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enrolment'));
      await tester.pumpAndSettle();
      expect(find.text('Currently enrolled'), findsOneWidget);
      expect(find.text('Stop lessons now'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(calls, contains('/rest/v1/rpc/browse_provider_profiles'));
      await tester.tap(find.text('Add a pupil'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'Fictional pupil two',
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Create pupil'),
            )
            .onPressed,
        isNull,
      );
      expect(
        find.textContaining('Your child is heard but never seen'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Eligible pupil can browse details and request a place', (
    tester,
  ) async {
    final calls = <String>[];
    final client = SupabaseClient(
      'https://example.test',
      'test',
      httpClient: MockClient((request) async {
        calls.add(request.url.path);
        if (request.url.path.endsWith('/request_marketplace_join')) {
          expect(jsonDecode(request.body), {'p_student': 'p1', 'p_org': 'o1'});
        }
        final result = switch (request.url.path) {
          '/rest/v1/students' => [
            {'id': 'p1', 'full_name': 'Fictional pupil'},
          ],
          '/rest/v1/enrolments' ||
          '/rest/v1/assignments' ||
          '/rest/v1/rpc/record_provider_view' ||
          '/rest/v1/rpc/provider_profile_reviews' => <dynamic>[],
          '/rest/v1/rpc/my_marketplace_requests' => [
            if (calls.contains('/rest/v1/rpc/request_marketplace_join'))
              {'org_id': 'o1', 'status': 'pending'},
          ],
          '/rest/v1/rpc/browse_provider_profiles' => [school],
          '/rest/v1/rpc/request_marketplace_join' => 'request-id',
          _ => throw StateError('Unexpected ${request.url.path}'),
        };
        return http.Response(
          jsonEncode(result),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    client.auth.stopAutoRefresh();
    await tester.binding.setSurfaceSize(const Size(600, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MarketplaceScreen(role: UserRole.parent, client: client),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fictional school'));
    await tester.pumpAndSettle();
    expect(find.text('Small classes'), findsOneWidget);
    await tester.tap(find.text('Request a place for Fictional pupil'));
    await tester.pumpAndSettle();
    expect(find.text('Request sent'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Pending'), findsOneWidget);
    await tester.tap(find.text('Fictional school').first);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Request sent'),
          )
          .onPressed,
      isNull,
    );
    expect(
      calls.where((path) => path.endsWith('/request_marketplace_join')),
      hasLength(1),
    );
  });
  testWidgets(
    'Admin edits an existing listing and a teacher accepts a request',
    (tester) async {
      final calls = <String>[];
      final client = SupabaseClient(
        'https://example.test',
        'test',
        httpClient: MockClient((request) async {
          calls.add(request.url.path);
          if (request.url.path.endsWith('/invite_pupil')) {
            expect(jsonDecode(request.body), {
              'p_name': 'Fictional learner',
              'p_email': 'guardian@example.test',
              'p_teacher': 't1',
              'p_track': 'reading',
            });
          }
          final result = switch (request.url.path) {
            '/rest/v1/rpc/invite_pupil' => '0123456789abcdef0123456789abcdef',
            '/rest/v1/rpc/marketplace_requests_for_org' => [
              {
                'id': 'r1',
                'student_id': 'p1',
                'student_name': 'Fictional pupil',
                'status': 'pending',
              },
            ],
            '/rest/v1/rpc/my_provider_profile' => [
              {
                'name': 'Fictional school',
                'kind': 'madrasa',
                'description': 'Existing details',
                'rate_minor': 2500,
                'currency': 'GBP',
                'published': true,
              },
            ],
            '/rest/v1/rpc/teaching_staff' => [
              {'id': 't1', 'full_name': 'Fictional teacher'},
            ],
            '/rest/v1/rpc/save_provider_profile_v2' ||
            '/rest/v1/rpc/review_marketplace_request' => null,
            _ => throw StateError('Unexpected ${request.url.path}'),
          };
          return http.Response(
            jsonEncode(result),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      client.auth.stopAutoRefresh();
      await tester.binding.setSurfaceSize(const Size(600, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MarketplaceScreen(role: UserRole.admin, client: client),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invite a family'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Fictional learner');
      await tester.enterText(
        find.byType(TextField).at(1),
        'guardian@example.test',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(calls, contains('/rest/v1/rpc/invite_pupil'));
      expect(find.textContaining('/invite/0123456789abcdef'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marketplace profile'));
      await tester.pumpAndSettle();
      expect(find.text('Existing details'), findsOneWidget);
      expect(find.text('25.00'), findsOneWidget);
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(calls, contains('/rest/v1/rpc/save_provider_profile_v2'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Let the listing editor's earlier success notice leave the queue.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fictional teacher'));
      await tester.pumpAndSettle();
      expect(calls, contains('/rest/v1/rpc/review_marketplace_request'));
      expect(
        find.text('Could not complete that action. Please try again.'),
        findsNothing,
      );
      expect(
        calls
            .where((path) => path.endsWith('/marketplace_requests_for_org'))
            .length,
        greaterThan(1),
      );
    },
  );
  testWidgets(
    'The selected family pupil is used rather than the first sibling',
    (tester) async {
      final browsed = <String>[];
      final client = SupabaseClient(
        'https://example.test',
        'test',
        httpClient: MockClient((request) async {
          dynamic result;
          switch (request.url.path) {
            case '/rest/v1/students':
              result = [
                {'id': 'first', 'full_name': 'Fictional first'},
                {'id': 'chosen', 'full_name': 'Fictional chosen'},
              ];
            case '/rest/v1/enrolments':
            case '/rest/v1/assignments':
            case '/rest/v1/rpc/browse_provider_profiles':
              result = <dynamic>[];
            case '/rest/v1/rpc/my_marketplace_requests':
              browsed.add(
                (jsonDecode(request.body) as Map)['p_student'] as String,
              );
              result = <dynamic>[];
            default:
              throw StateError('Unexpected ${request.url.path}');
          }
          return http.Response(
            jsonEncode(result),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      client.auth.stopAutoRefresh();
      await tester.binding.setSurfaceSize(const Size(600, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MarketplaceScreen(
            role: UserRole.parent,
            client: client,
            initialStudentId: 'chosen',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(browsed, ['chosen']);
    },
  );

  for (final role in [UserRole.student, UserRole.parent]) {
    testWidgets(
      '${role.name} can see an individual profile without a selected pupil',
      (tester) async {
        final calls = <String>[];
        final client = SupabaseClient(
          'https://example.test',
          'test',
          httpClient: MockClient((request) async {
            calls.add(request.url.path);
            final result = switch (request.url.path) {
              '/rest/v1/rpc/browse_provider_profiles' => [
                {
                  ...school,
                  'name': 'Fictional tutor',
                  'kind': 'individual',
                  'qualifications': 'Reading certificate',
                },
              ],
              '/rest/v1/rpc/provider_profile_reviews' => [
                {'body': 'Clear teaching', 'rating': 4},
              ],
              '/rest/v1/rpc/record_provider_view' => null,
              '/rest/v1/students' when role == UserRole.parent => <dynamic>[],
              _ => throw StateError('Unexpected ${request.url.path}'),
            };
            return http.Response(
              jsonEncode(result),
              200,
              request: request,
              headers: {'content-type': 'application/json'},
            );
          }),
        );
        client.auth.stopAutoRefresh();
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MarketplaceScreen(role: role, client: client),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Fictional tutor'), findsOneWidget);
        if (role == UserRole.student) {
          expect(find.text('Add a pupil'), findsNothing);
        }
        await tester.tap(find.text('Fictional tutor'));
        await tester.pumpAndSettle();
        expect(find.text('Reading certificate'), findsOneWidget);
        expect(find.text('Clear teaching'), findsOneWidget);
        expect(find.textContaining('Request a place for'), findsNothing);
        expect(
          calls.where((path) => path.endsWith('/record_provider_view')),
          hasLength(1),
        );
        if (role == UserRole.student) {
          expect(calls, isNot(contains('/rest/v1/students')));
        }
      },
    );
  }
}
