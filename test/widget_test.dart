import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ssw3401/main.dart';

void main() {
  testWidgets('Quiz progresses through all questions, scores, and resets cleanly',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Interactive Quiz'));
    await tester.pumpAndSettle();

    expect(find.text('Question 1 of 6'), findsOneWidget);

    // Answer all 6 questions by selecting option A each time.
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('A'));
      await tester.pump();
      await tester.tap(find.text('Submit Answer'));
      await tester.pump();

      final nextLabel = i < 5 ? 'Next Question' : 'Finish & View Score';
      await tester.tap(find.text(nextLabel));
      await tester.pumpAndSettle();
    }

    expect(find.text('Quiz Complete'), findsOneWidget);
    expect(find.text('2 / 6 (33%)'), findsOneWidget);

    await tester.tap(find.text('Retake Quiz'));
    await tester.pumpAndSettle();

    expect(find.text('Question 1 of 6'), findsOneWidget);
    expect(find.text('Score: 0'), findsOneWidget);
  });

  testWidgets('TTS screen opens with controls and pops cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Text-to-Speech (TTS)'));
    await tester.pumpAndSettle();

    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('Speech Rate'), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(2));

    // Pop back to trigger dispose().
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('SSW3401 Lab 3'), findsOneWidget);
  });
}
