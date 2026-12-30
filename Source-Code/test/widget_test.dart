import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:evacuation_flow/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Splash transitions to onboarding on first launch', (tester) async {
    await tester.pumpWidget(
      const EvacuationFlowApp(splashDuration: Duration(milliseconds: 50)),
    );

    expect(find.text('Plan Safe. Evacuate Smart.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();

    expect(find.text('Organize Building Layouts'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('Onboarding leads to registration and home dashboard', (tester) async {
    await tester.pumpWidget(
      const EvacuationFlowApp(initialStage: AppStage.onboarding),
    );

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);

    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    expect(find.text('Create Safety Account'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Alex Rivera');
    await tester.enterText(fields.at(1), 'alex@evacuationflow.app');
    await tester.enterText(fields.at(2), 'safe1234');

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Alex'), findsOneWidget);
    expect(find.text('Building Evacuation Readiness'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Buildings'), findsWidgets);
    expect(find.text('Routes'), findsOneWidget);
    expect(find.text('Plans'), findsOneWidget);
  });
}
