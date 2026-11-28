import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:http/testing.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/marketplace/marketplace_screen.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets(
    'Parent requests the selected programme and both inboxes show its saved rate',
    (tester) async {
      var requested = false;
      final receipt = {
        'id': 'request-1',
        'org_id': 'school',
        'student_name': 'Fictional learner',
        'status': 'pending',
        'programme_title': 'Small-group reading',
        'rate_minor': 3200,
        'currency': 'GBP',
      };
      final client = SupabaseClient(
        'https://example.test',
        'test',
        httpClient: MockClient((req) async {
          dynamic result;
          switch (req.url.path) {
            case '/rest/v1/students':
              result = [
                {'id': 'pupil', 'full_name': 'Fictional learner'},
              ];
            case '/rest/v1/rpc/browse_provider_profiles':
              result = [
                {
                  'org_id': 'school',
                  'name': 'Fictional academy',
                  'kind': 'madrasa',
                  'rate_minor': 2000,
                  'currency': 'GBP',
                  'programmes': [
                    {
                      'id': 'programme-1',
                      'title': 'Small-group reading',
                      'lesson_details': 'Paired practice',
                      'rate_minor': 3500,
                      'currency': 'GBP',
                    },
                  ],
                },
              ];
            case '/rest/v1/rpc/request_marketplace_programme':
              expect(jsonDecode(req.body), {
                'p_student': 'pupil',
                'p_org': 'school',
                'p_programme': 'programme-1',
              });
              requested = true;
              result = 'request-1';
            case '/rest/v1/rpc/my_marketplace_requests':
            case '/rest/v1/rpc/marketplace_requests_for_org':
              result = [if (requested) receipt];
            case '/rest/v1/assignments':
            case '/rest/v1/enrolments':
            case '/rest/v1/rpc/record_provider_view':
            case '/rest/v1/rpc/provider_profile_reviews':
            case '/rest/v1/rpc/my_provider_profile':
              result = [];
            default:
              throw StateError('Unexpected ${req.url.path}');
          }
          return http.Response(
            jsonEncode(result),
            200,
            request: req,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      client.auth.stopAutoRefresh();
      await tester.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Widget market(UserRole role) => MaterialApp(
        key: ValueKey(role),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MarketplaceScreen(role: role, client: client),
      );
      await tester.pumpWidget(market(UserRole.parent));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fictional academy'));
      await tester.pumpAndSettle();
      final programme = find.text('Small-group reading');
      await tester.ensureVisible(programme);
      await tester.tap(programme);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Request a place for Fictional learner'));
      await tester.pumpAndSettle();
      expect(requested, isTrue);
      final savedRate = find.textContaining('Small-group reading · £32.00');
      expect(savedRate, findsOneWidget);
      expect(find.text('Request sent'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(savedRate, findsOneWidget);
      await tester.pumpWidget(market(UserRole.teacher));
      await tester.pumpAndSettle();
      expect(savedRate, findsOneWidget);
      expect(find.text('Fictional learner'), findsOneWidget);
    },
  );
}
