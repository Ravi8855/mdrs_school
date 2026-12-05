import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdrs_mobile_app/screens/features/features_screen.dart';
import 'package:mdrs_mobile_app/screens/features/teacher_zone_screen.dart';

void main() {
  testWidgets('FeaturesScreen navigates cleanly to TeacherZoneScreen with photos',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(home: FeaturesScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Teacher Zone'), findsOneWidget);

    await tester.ensureVisible(find.text('Teacher Zone'));
    await tester.tap(find.text('Teacher Zone'));
    await tester.pumpAndSettle();

    expect(find.byType(TeacherZoneScreen), findsOneWidget);
    expect(find.text('Mentors of MDRS Dorigudda'), findsOneWidget);
    expect(find.text('Gallery Reel (8 Photos)'), findsOneWidget);
    expect(find.text('All (8)'), findsOneWidget);

    // Filter tap verification
    await tester.tap(find.text('Celebrations (3)'));
    await tester.pumpAndSettle();
    expect(find.text('Morning Flag Hoisting & Campus Assembly'), findsOneWidget);

    // Lightbox open & close verification
    await tester.tap(find.text('Morning Flag Hoisting & Campus Assembly'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.textContaining('1 / 3'), findsOneWidget);
  });
}
