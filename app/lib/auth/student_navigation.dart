import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/shell/shell.dart';
import '../l10n/app_localizations.dart';
import '../l10n/student_navigation_strings.dart';
import '../l10n/recap_strings.dart';

/// The call listener lives above the tabs. Recap reloads on each visit.
class StudentNavigation extends StatefulWidget {
  const StudentNavigation({
    super.key,
    required this.calls,
    required this.home,
    required this.reader,
    required this.profile,
    required this.recap,
  });
  final Widget Function(VoidCallback goHome) calls;
  final Widget Function() recap;
  final Widget Function(VoidCallback openProfile) home;
  final Widget Function(bool visible) reader;
  final Widget Function(int visits) profile;

  @override
  State<StudentNavigation> createState() => _StudentNavigationState();
}

class _StudentNavigationState extends State<StudentNavigation> {
  int tab = 0, profileVisits = 0;
  final visited = {0};

  void select(int i) {
    if (tab == i) return;
    setState(() {
      tab = i;
      visited.add(i);
      if (i == 3) profileVisits++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final names = StudentNavigationStrings.of(context);
    final items = [
      NavItem(icon: LucideIcons.house, label: names.home),
      NavItem(icon: LucideIcons.bookOpen, label: names.quran),
      NavItem(
        icon: LucideIcons.rotateCcw,
        label: RecapStrings.of(context).title,
      ),
      NavItem(icon: LucideIcons.userRound, label: l.profileDetails),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 880;
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(0);
      },
      child: Scaffold(
        bottomNavigationBar: wide
            ? null
            : FloatingNavBar(
                items: items,
                selectedIndex: tab,
                onSelected: select,
              ),
        body: SafeArea(
          bottom: false,
          child: Row(
            children: [
              if (wide)
                SizedBox(
                  width: 178,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
                    child: Column(
                      children: [
                        for (final (i, item) in items.indexed)
                          RailItem(
                            icon: item.icon,
                            label: item.label,
                            selected: tab == i,
                            onTap: () => select(i),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                key: const ValueKey('pupil-body'),
                child: Column(
                  children: [
                    widget.calls(() => select(0)),
                    Expanded(
                      child: IndexedStack(
                        index: tab,
                        children: [
                          widget.home(() => select(2)),
                          if (visited.contains(1))
                            TickerMode(
                              enabled: tab == 1,
                              child: widget.reader(tab == 1),
                            )
                          else
                            const SizedBox.shrink(),
                          if (tab == 2)
                            widget.recap()
                          else
                            const SizedBox.shrink(),
                          if (visited.contains(3))
                            widget.profile(profileVisits)
                          else
                            const SizedBox.shrink(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
