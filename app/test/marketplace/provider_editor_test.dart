import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:http/testing.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/marketplace/provider_editor.dart';
import 'package:madrasa_platform/marketplace/teaching_sample.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  final teacher = {
    'name': 'Fictional tutor',
    'kind': 'individual',
    'verified': false,
    'published': false,
    'description': 'Slow group revision',
    'rate_minor': 1205,
    'currency': 'GBP',
    'lesson_details': 'Four lessons',
    'video_url': 'demo:revision',
    'qualifications': 'Example teaching certificate',
    'view_count': 3,
  };
  Future<void> open(
    WidgetTester tester,
    Map<String, dynamic> row,
    List<Map<String, dynamic>> writes,
  ) async {
    final client = SupabaseClient(
      'https://example.test',
      'test',
      httpClient: MockClient((req) async {
        expect(req.url.path, '/rest/v1/rpc/save_provider_profile');
        writes.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response(
          'null',
          200,
          request: req,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    client.auth.stopAutoRefresh();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProviderEditorScreen(client: client, profile: row),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Independent teacher previews a teaching sample and saves a private draft',
    (tester) async {
      final writes = <Map<String, dynamic>>[];
      await open(tester, teacher, writes);
      await tester.tap(find.byTooltip('Preview profile'));
      await tester.pumpAndSettle();
      expect(find.text('Fictional tutor'), findsOneWidget);
      expect(find.text('Independent teacher'), findsOneWidget);
      expect(find.text('£12.05 per month'), findsOneWidget);
      expect(
        tester.widget<TeachingSample>(find.byType(TeachingSample)).source,
        'demo:revision',
      );
      expect(find.text('Profile views · 3'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save draft'));
      expect(find.text('Publish profile'), findsNothing);
      await tester.tap(find.text('Save draft'));
      await tester.pump();
      expect(writes.single, {
        'p_description': 'Slow group revision',
        'p_rate_minor': 1205,
        'p_currency': 'GBP',
        'p_lesson_details': 'Four lessons',
        'p_qualifications': 'Example teaching certificate',
        'p_video_url': 'demo:revision',
        'p_published': false,
      });
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Publishing requires an explicit confirmation and a valid price',
    (tester) async {
      final writes = <Map<String, dynamic>>[];
      await open(tester, {...teacher, 'verified': true}, writes);
      final price = find.widgetWithText(TextFormField, 'Monthly price');
      await tester.ensureVisible(price);
      await tester.enterText(price, '12.123');
      final publish = find.widgetWithText(FilledButton, 'Publish profile');
      await tester.ensureVisible(publish);
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a monthly price in the selected currency.'),
        findsOneWidget,
      );
      expect(writes, isEmpty);
      await tester.ensureVisible(price);
      await tester.enterText(price, '12,15');
      await tester.ensureVisible(publish);
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(find.text('Publish this profile?'), findsOneWidget);
      expect(writes, isEmpty);
      await tester.tap(
        find.descendant(of: find.byType(AlertDialog), matching: publish),
      );
      await tester.pumpAndSettle();
      expect(writes.single['p_published'], true);
      expect(writes.single['p_rate_minor'], 1215);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    },
  );
}
