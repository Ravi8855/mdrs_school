import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdrs_mobile_app/screens/features/celebrations_screen.dart';
import 'package:mdrs_mobile_app/screens/features/features_screen.dart';

void main() {
  testWidgets(
      'FeaturesScreen navigates cleanly to CelebrationsScreen with 7 celebration photos',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(home: FeaturesScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Celebrations'), findsOneWidget);

    await tester.ensureVisible(find.text('Celebrations'));
    await tester.tap(find.text('Celebrations'));
    await tester.pumpAndSettle();

    expect(find.byType(CelebrationsScreen), findsOneWidget);
    expect(find.text('Samvidhana Dinacharane & Student Tribute'), findsOneWidget);

    await tester.tap(find.text('Samvidhana Dinacharane & Student Tribute'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.textContaining('1 / 7'), findsOneWidget);
  });
}
