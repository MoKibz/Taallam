import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:madrasa_platform/auth/teacher_workspace.dart';
import 'package:madrasa_platform/core/shell/shell.dart';
import 'package:madrasa_platform/core/theme.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';

Widget host(Widget child, {bool reduced = false}) => MaterialApp(
  theme: madrasaTheme(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Scaffold(body: child),
  ),
);

Student pupil(String id, String name, String track) => Student.fromJson({
  'id': id,
  'full_name': name,
  'track': track,
  'mushaf_layout': 'madani15',
  'picture': 'car',
  'created_at': '2026-11-27',
});

void main() {
  testWidgets('the floating bar moves its pill and reports the selection', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var index = 0;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => Align(
            alignment: Alignment.bottomCenter,
            child: FloatingNavBar(
              selectedIndex: index,
              onSelected: (i) => setState(() => index = i),
              items: const [
                NavItem(icon: LucideIcons.calendarDays, label: 'Today'),
                NavItem(icon: LucideIcons.users, label: 'Students'),
                NavItem(icon: LucideIcons.mail, label: 'Updates', count: 2),
                NavItem(icon: LucideIcons.layoutGrid, label: 'More'),
              ],
            ),
          ),
        ),
      ),
    );
    double pill() => tester
        .widget<AnimatedPositionedDirectional>(
          find.byType(AnimatedPositionedDirectional),
        )
        .start!;
    expect(pill(), 0);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Today')),
      matchesSemantics(
        label: 'Today',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel('Updates 2'), findsOneWidget);
    expect(find.byTooltip('More'), findsOneWidget);

    await tester.tap(find.text('Students'));
    await tester.pumpAndSettle();
    expect(index, 1);
    expect(pill(), greaterThan(0));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Students')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Today')),
      isSemantics(isSelected: false),
    );
    expect(
      tester.getSize(find.bySemanticsLabel('More')).height,
      greaterThanOrEqualTo(MadrasaSpace.tap),
    );
    handle.dispose();
  });

  testWidgets('Students chips filter the list by track and needs help', (
    tester,
  ) async {
    final pupils = [
      pupil('a', 'Ahmed', 'reading'),
      pupil('m', 'Maryam', 'hifz'),
      pupil('z', 'Zayd', 'both'),
    ];
    var filter = StudentFilter.all;
    await tester.pumpWidget(
      host(
        reduced: true,
        StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              ChipRow<StudentFilter>(
                selected: filter,
                onSelected: (v) => setState(() => filter = v),
                items: const [
                  ChipItem(StudentFilter.all, 'All'),
                  ChipItem(StudentFilter.reading, 'Reading'),
                  ChipItem(StudentFilter.hifz, 'Hifz'),
                  ChipItem(StudentFilter.help, 'Needs help'),
                ],
              ),
              for (final s in filterPupils(
                pupils,
                filter: filter,
                flagged: {'a'},
              ))
                ShellRow(title: s.fullName),
            ],
          ),
        ),
      ),
    );
    List<String> names() => tester
        .widgetList<ShellRow>(find.byType(ShellRow))
        .map((r) => r.title)
        .toList();
    expect(names(), ['Ahmed', 'Maryam', 'Zayd']);
    await tester.tap(find.text('Reading'));
    await tester.pump();
    expect(names(), ['Ahmed', 'Zayd']);
    await tester.tap(find.text('Hifz'));
    await tester.pump();
    expect(names(), ['Maryam', 'Zayd']);
    await tester.tap(find.text('Needs help'));
    await tester.pump();
    expect(names(), ['Ahmed']);
    expect(filterPupils(pupils, query: ' mar ', filter: StudentFilter.hifz), [
      pupils[1],
    ]);
  });

  testWidgets('an empty state reads as one sentence group', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        const EmptyState(
          icon: LucideIcons.mailCheck,
          title: 'All sent',
          message: 'No updates awaiting review.',
        ),
      ),
    );
    expect(find.text('All sent'), findsOneWidget);
    expect(find.text('No updates awaiting review.'), findsOneWidget);
    expect(
      find.bySemanticsLabel('All sent\nNo updates awaiting review.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    handle.dispose();
  });
}
