import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnmate/main.dart';

void main() {
  testWidgets('LearnMate login screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const LearnMateApp());
    await tester.pumpAndSettle();

    expect(find.text('LearnMate:'), findsOneWidget);
    expect(find.text('Your Learning Companion'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });
}
