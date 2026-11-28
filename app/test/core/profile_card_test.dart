import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/core/theme.dart';
import 'package:madrasa_platform/core/profile_card.dart';

void main() {
  for (final rtl in [false, true]) {
    testWidgets(
      'a narrow profile card wraps enlarged identity text, RTL $rtl',
      (t) async {
        final name = rtl
            ? 'مريم عبد الرحمن'
            : 'Fictional learner with a long name';
        await t.pumpWidget(
          MaterialApp(
            theme: madrasaTheme(rtl ? Brightness.dark : Brightness.light, true),
            home: Scaffold(
              body: Directionality(
                textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                child: MediaQuery(
                  data: const MediaQueryData(
                    textScaler: TextScaler.linear(1.6),
                  ),
                  child: SizedBox(
                    width: 268,
                    child: ProfileCard(
                      name: name,
                      detail: 'Reading',
                      avatar: const CircleAvatar(child: Icon(Icons.person)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(t.takeException(), isNull);
        expect(find.text(name), findsOneWidget);
        expect(find.text('Reading'), findsOneWidget);
        final avatar = t.getCenter(find.byType(CircleAvatar)).dx;
        final label = t.getCenter(find.text(name)).dx;
        expect(rtl ? avatar > label : avatar < label, isTrue);
      },
    );
  }
}
