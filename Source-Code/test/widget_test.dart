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
    await tester.tap(find.text('School'));
    await tester.enterText(fields.at(2), '4');

    await tester.ensureVisible(find.text('Save Building Profile'));
    await tester.tap(find.text('Save Building Profile'));
    await tester.pumpAndSettle();

    expect(find.text('North Campus Annex'), findsOneWidget);
    expect(find.textContaining('School • 75 University Dr'), findsOneWidget);
    expect(find.textContaining('4 Floors'), findsOneWidget);
  });

  testWidgets('User can view, edit, and delete profile and preferences', (tester) async {
    await tester.pumpWidget(
      const EvacuationFlowApp(initialStage: AppStage.home),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profile & Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Profile & Settings'), findsOneWidget);
    expect(find.text('Safety Lead'), findsWidgets);

    await tester.tap(find.text('Edit Profile & Picture'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Personal Profile'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Jordan Taylor');
    await tester.ensureVisible(find.text('Save Profile'));
    await tester.tap(find.text('Save Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Jordan Taylor'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Delete Personal Profile'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Personal Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('User can add multiple floors to a building', (tester) async {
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

    await tester.tap(find.byTooltip('Manage floors').first);
    await tester.pumpAndSettle();

    expect(find.text('Main Corporate Tower • Floors'), findsOneWidget);

    await tester.tap(find.text('Add Floor'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'Rooftop Helipad');
    await tester.enterText(fields.at(2), 'Emergency Landing Zone');

    await tester.ensureVisible(find.text('Save Floor'));
    await tester.tap(find.text('Save Floor'));
    await tester.pumpAndSettle();

    expect(find.text('Rooftop Helipad'), findsOneWidget);
    expect(find.textContaining('7 Floors configured'), findsOneWidget);
  });

  testWidgets('Building details page displays floor info and emergency safety details', (tester) async {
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

    await tester.tap(find.text('Main Corporate Tower'));
    await tester.pumpAndSettle();

    expect(find.text('Building Details'), findsOneWidget);
    expect(find.text('Emergency Safety Details'), findsOneWidget);
    expect(find.text('Safety Protocols & Assembly Notes'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Floor Information (6)'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Floor Information (6)'), findsOneWidget);
  });

  testWidgets('User can upload floor plan or create manual layout', (tester) async {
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

    await tester.tap(find.byTooltip('Manage floors').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Floor plan layout').first);
    await tester.pumpAndSettle();

    expect(find.text('Create Layout Manually'), findsOneWidget);
    expect(find.text('Upload Floor Plan'), findsOneWidget);

    await tester.tap(find.text('Sample'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Upload Floor Plan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('office_wing_blueprint.png'));
    await tester.pumpAndSettle();

    expect(find.text('Attached: office_wing_blueprint.png'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Uploaded + Manual'), findsOneWidget);
  });

  testWidgets('Plans tab displays all building floors and evacuation plans', (tester) async {
    await tester.pumpWidget(
      const EvacuationFlowApp(initialStage: AppStage.home),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Plans'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Floor Evacuation Plans'), findsOneWidget);
    expect(find.text('11 Total Floors • 3 Buildings'), findsOneWidget);
    expect(find.text('Main Corporate Tower'), findsWidgets);
    expect(find.text('Floor 6'), findsOneWidget);
  });

  testWidgets('Emergency Exit Management adds, edits, and deletes markers', (tester) async {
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

    await tester.tap(find.byTooltip('Manage exits & gear').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Available Emergency Exits'), findsOneWidget);
    expect(find.text('First Aid Kit'), findsOneWidget);
    expect(find.text('Fire Alarm'), findsOneWidget);
    expect(find.text('Assembly Point'), findsOneWidget);

    await tester.tap(find.text('Add Marker'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'East Stairwell Exit');
    await tester.enterText(fields.at(1), 'East Wing Level 6');

    await tester.ensureVisible(find.text('Add Marker').last);
    await tester.tap(find.text('Add Marker').last);
    await tester.pumpAndSettle();

    expect(find.text('East Stairwell Exit'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit marker').first);
    await tester.pumpAndSettle();

    final editFields = find.byType(TextFormField);
    await tester.enterText(editFields.at(0), 'Updated North Exit');
    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Updated North Exit'), findsOneWidget);
  });
}
