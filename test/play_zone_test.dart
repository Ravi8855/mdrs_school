import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdrs_mobile_app/data/batch2015_roster.dart';
import 'package:mdrs_mobile_app/data/static_data.dart';
import 'package:mdrs_mobile_app/screens/games/bell_rush_screen.dart';
import 'package:mdrs_mobile_app/screens/games/name_scramble_screen.dart';
import 'package:mdrs_mobile_app/screens/games/play_zone_screen.dart';
import 'package:mdrs_mobile_app/screens/games/squad_maker_screen.dart';
import 'package:mdrs_mobile_app/screens/games/who_got_caught_screen.dart';
import 'package:mdrs_mobile_app/screens/main_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Batch2015Roster stays 100% synced with all 36 StaticData.batch2015 names', () {
    expect(Batch2015Roster.friends.length, 36);
    expect(
      Batch2015Roster.friends.map((f) => f.name).toList(),
      equals(StaticData.batch2015),
    );
    // Ensure Name Scramble clues never leak the student name
    for (final friend in Batch2015Roster.friends) {
      expect(
        friend.scrambleClue.toLowerCase().contains(friend.name.toLowerCase()),
        isFalse,
        reason: 'Clue for ${friend.name} should not contain the name',
      );
    }
    // Ensure every Bell Rush challenge has >= 1 match and >= 5 non-matches
    for (final challenge in Batch2015Roster.bellRushChallenges) {
      final matches = Batch2015Roster.friends.where(challenge.matcher).length;
      final nonMatches = Batch2015Roster.friends.length - matches;
      expect(matches, greaterThanOrEqualTo(1), reason: challenge.tag);
      expect(nonMatches, greaterThanOrEqualTo(5), reason: challenge.tag);
    }
  });

  testWidgets('MainShell replaces Feedback bottom nav tab with Play Zone',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pump();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Batches'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
    expect(find.text('Features'), findsOneWidget);
    expect(find.text('Play Zone'), findsWidgets);
    expect(find.text('Feedback'), findsNothing);

    await tester.tap(find.text('Play Zone').first);
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(PlayZoneScreen), findsOneWidget);
    expect(find.text('Who Got Caught?'), findsOneWidget);
    expect(find.text('Hostel Squad Maker'), findsOneWidget);
    expect(find.text('30s Hostel Bell Rush'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Name Scramble'),
      150,
      scrollable: find.descendant(
        of: find.byType(PlayZoneScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Name Scramble'), findsOneWidget);
  });

  testWidgets('NameScrambleScreen gameplay works cleanly without reveal option',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: NameScrambleScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Reveal'), findsNothing);
    expect(find.textContaining('reveal'), findsNothing);
    expect(find.textContaining('Show Answer'), findsNothing);
    expect(find.textContaining('Show Name'), findsNothing);
    expect(find.text('Skip to Another Friend'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('Clear'), findsOneWidget);
    expect(find.text('Shuffle'), findsOneWidget);

    await tester.tap(find.text('Need Clue?'));
    await tester.pump();
    expect(find.textContaining('💡 Clue:'), findsOneWidget);

    await tester.ensureVisible(find.text('Skip to Another Friend'));
    await tester.tap(find.text('Skip to Another Friend'));
    await tester.pump();
    expect(find.textContaining('Reveal'), findsNothing);
    expect(find.textContaining('Was:'), findsNothing);
  });

  testWidgets('WhoGotCaughtScreen shows question first before spin',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: WhoGotCaughtScreen()));
    await tester.pumpAndSettle();

    expect(find.text('STEP 1 • SET QUESTION FIRST'), findsOneWidget);
    expect(find.text('STEP 2: SPIN THE WHEEL!'), findsOneWidget);
    expect(find.text('36/36 left'), findsOneWidget);

    await tester.ensureVisible(find.text('STEP 2: SPIN THE WHEEL!'));
    await tester.tap(find.text('STEP 2: SPIN THE WHEEL!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2900));
    expect(find.textContaining('CAUGHT BY FATE'), findsOneWidget);
    expect(find.textContaining('WhatsApp'), findsNothing);
    expect(find.textContaining('Copy Result'), findsNothing);
  });

  testWidgets('SquadMakerScreen and BellRushScreen render and start cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SquadMakerScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Spin Full Squad!'), findsOneWidget);

    await tester.tap(find.text('Spin Full Squad!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.textContaining('WhatsApp'), findsNothing);
    expect(find.textContaining('Copy Squad'), findsNothing);

    await tester.pumpWidget(const MaterialApp(home: BellRushScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Start 30s Challenge!'), findsOneWidget);

    await tester.tap(find.text('Start 30s Challenge!'));
    await tester.pump();
    expect(find.text('30s'), findsOneWidget);
  });
}
