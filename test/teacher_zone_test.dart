import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdrs_mobile_app/screens/features/features_screen.dart';
import 'package:mdrs_mobile_app/screens/features/teacher_zone_screen.dart';

void main() {
  testWidgets(
      'FeaturesScreen navigates cleanly to streamlined TeacherZoneScreen with 8 photos',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(home: FeaturesScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Teacher Zone'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teacher Zone'));
    await tester.pumpAndSettle();

    expect(find.byType(TeacherZoneScreen), findsOneWidget);
    expect(find.text('Morning Flag Hoisting & Campus Assembly'), findsOneWidget);
    expect(find.text('Our Guiding Faculty'), findsNothing);
    expect(find.text("Open Teachers' Soundboard"), findsNothing);
    expect(find.text('Mentors of MDRS Dorigudda'), findsNothing);
    expect(find.text('Gallery Reel (8 Photos)'), findsNothing);

    await tester.tap(find.text('Morning Flag Hoisting & Campus Assembly'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.textContaining('1 / 8'), findsOneWidget);
  });
}
