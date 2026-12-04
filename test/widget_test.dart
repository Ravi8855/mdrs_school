import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdrs_mobile_app/main.dart';
import 'package:mdrs_mobile_app/screens/intro/intro_screen.dart';
import 'package:mdrs_mobile_app/screens/main_shell.dart';

void main() {
  testWidgets('MDRS App shows mobile-view pink intro with ONLY MDRS text then enters MainShell',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MdrsApp());
    expect(find.byType(MdrsApp), findsOneWidget);
    expect(find.byType(IntroScreen), findsOneWidget);

    final introScaffold = tester.widget<Scaffold>(
      find.descendant(
        of: find.byType(IntroScreen),
        matching: find.byType(Scaffold),
      ),
    );
    expect(introScaffold.backgroundColor, const Color(0xFFF68CB8));

    // Only the 4 MDRS letters should exist inside IntroScreen (no extra subtitle text)
    final introTexts = find.descendant(
      of: find.byType(IntroScreen),
      matching: find.byType(Text),
    );
    expect(introTexts, findsNWidgets(4));
    expect(find.text('M'), findsOneWidget);
    expect(find.text('D'), findsOneWidget);
    expect(find.text('R'), findsOneWidget);
    expect(find.text('S'), findsOneWidget);

    // Advance past the 2400ms splash animation so IntroScreen removes itself
    await tester.pump(const Duration(milliseconds: 2450));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(IntroScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('Tapping IntroScreen enters MainShell immediately',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MdrsApp());
    expect(find.byType(IntroScreen), findsOneWidget);

    await tester.tap(find.byType(IntroScreen));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(IntroScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
  });
}
