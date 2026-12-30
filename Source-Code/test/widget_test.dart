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
    await tester.scrollUntilVisible(
      find.text('Main Corporate Tower'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Main Corporate Tower'), findsOneWidget);
  });

  testWidgets('User can add a new building profile and view it in Buildings tab', (tester) async {
    await tester.pumpWidget(
      const EvacuationFlowApp(initialStage: AppStage.home),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Buildings'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Building Profiles'), findsOneWidget);
    expect(find.text('Main Corporate Tower'), findsOneWidget);

    await tester.tap(find.text('Add Building'));
    await tester.pumpAndSettle();

    expect(find.text('Add Building Profile'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'North Campus Annex');
    await tester.enterText(fields.at(1), '75 University Dr');

    await tester.ensureVisible(find.text('Save Building Profile'));
    await tester.tap(find.text('Save Building Profile'));
    await tester.pumpAndSettle();

    expect(find.text('North Campus Annex'), findsOneWidget);
  });
}
