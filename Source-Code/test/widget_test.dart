import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:evacuation_flow/app.dart';
import 'package:evacuation_flow/models/building_template.dart';
import 'package:evacuation_flow/models/building_profile.dart';
import 'package:evacuation_flow/services/auth_service.dart';
import 'package:evacuation_flow/services/building_service.dart';
import 'package:evacuation_flow/services/evacuation_analysis_service.dart';
import 'package:evacuation_flow/services/pdf_report_service.dart';

class _SeededBuildingService extends BuildingService {
  _SeededBuildingService(this.building);

  final BuildingProfile building;

  @override
  Future<List<BuildingProfile>> loadBuildings() async => [building];

  @override
  Future<void> saveBuildings(List<BuildingProfile> buildings) async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Evacuation route path goes around mapped walls', () {
    final floor = FloorPlan(
      id: 'floor-1',
      levelNumber: 1,
      name: 'Floor 1',
      layoutCols: 3,
      layoutRows: 3,
      layoutCells: [
        LayoutCellType.corridor,
        LayoutCellType.wall,
        LayoutCellType.exit,
        LayoutCellType.corridor,
        LayoutCellType.corridor,
        LayoutCellType.corridor,
        LayoutCellType.wall,
        LayoutCellType.wall,
        LayoutCellType.wall,
      ],
      markers: const [
        SafetyMarker(
          id: 'exit-1',
          category: SafetyCategory.exit,
          label: 'North Exit',
          location: 'Floor 1 • North',
          row: 1,
          col: 3,
          isVerified: true,
        ),
      ],
    );
    const route = EvacuationRoutePlan(
      id: 'route-1',
      floorId: 'floor-1',
      fromLocation: 'Room 101',
      exitMarkerId: 'exit-1',
      exitLabel: 'North Exit',
      startRow: 1,
      startCol: 1,
    );

    expect(route.findPathOnFloor(floor), [0, 3, 4, 5, 2]);
  });

  test('Route planning rejects unknown cells and unverified exits', () {
    final floor = FloorPlan(
      id: 'unsafe-floor',
      levelNumber: 1,
      name: 'Floor 1',
      layoutCols: 3,
      layoutRows: 1,
      layoutCells: [
        LayoutCellType.corridor,
        LayoutCellType.empty,
        LayoutCellType.exit,
      ],
      markers: const [
        SafetyMarker(
          id: 'unsafe-exit',
          category: SafetyCategory.exit,
          label: 'Exit',
          location: 'Floor 1',
          row: 1,
          col: 3,
          isVerified: true,
        ),
      ],
    );
    const route = EvacuationRoutePlan(
      id: 'unsafe-route',
      floorId: 'unsafe-floor',
      fromLocation: 'Room 1',
      exitMarkerId: 'unsafe-exit',
      exitLabel: 'Exit',
      startRow: 1,
      startCol: 1,
    );

    expect(route.findPathOnFloor(floor), isNull);
    expect(
      route.findPathOnFloor(
        floor.copyWith(
          markers: [floor.markers.single.copyWith(isVerified: false)],
        ),
      ),
      isNull,
    );
  });

  test(
    'Step-free route suggestions avoid stairs and persist their setting',
    () {
      final floor = FloorPlan(
        id: 'accessible-floor',
        levelNumber: 1,
        name: 'Floor 1',
        layoutCols: 3,
        layoutRows: 3,
        layoutCells: [
          LayoutCellType.room,
          LayoutCellType.stairs,
          LayoutCellType.exit,
          LayoutCellType.corridor,
          LayoutCellType.corridor,
          LayoutCellType.corridor,
          LayoutCellType.wall,
          LayoutCellType.wall,
          LayoutCellType.wall,
        ],
        markers: const [
          SafetyMarker(
            id: 'accessible-exit',
            category: SafetyCategory.exit,
            label: 'Exit',
            location: 'Floor 1',
            row: 1,
            col: 3,
            isVerified: true,
          ),
        ],
      );
      const route = EvacuationRoutePlan(
        id: 'accessible-route',
        floorId: 'accessible-floor',
        fromLocation: 'Room 1',
        exitMarkerId: 'accessible-exit',
        exitLabel: 'Exit',
        startRow: 1,
        startCol: 1,
        accessible: true,
      );

      expect(route.findPathOnFloor(floor), [0, 3, 4, 5, 2]);
      expect(EvacuationRoutePlan.fromJson(route.toJson()).accessible, isTrue);
    },
  );

  test('Room tiles persist in a saved floor map', () {
    final floor = FloorPlan(
      id: 'floor-rooms',
      levelNumber: 1,
      name: 'Floor 1',
      layoutCols: 2,
      layoutRows: 1,
      layoutCells: [LayoutCellType.room, LayoutCellType.corridor],
    );

    final restored = FloorPlan.fromJson(floor.toJson());

    expect(restored.layoutCells, [
      LayoutCellType.room,
      LayoutCellType.corridor,
    ]);
  });

  test('Building templates create labeled editable floor maps', () {
    expect(BuildingTemplate.available.map((template) => template.name), [
      'Apartment',
      'School',
      'College',
      'Hospital',
      'Office Building',
    ]);

    for (final template in BuildingTemplate.available) {
      final floor = template.createFloorPlans('template-building', 1).single;
      final restored = FloorPlan.fromJson(floor.toJson());

      expect(floor.layoutTemplateName, template.nameForLabel);
      expect(floor.layoutCells, contains(LayoutCellType.room));
      expect(floor.layoutCells, contains(LayoutCellType.corridor));
      expect(floor.detectedExits, hasLength(template.exitsPerFloor));
      expect(restored.layoutTemplateName, template.nameForLabel);
    }
  });

  test(
    'Evacuation analysis flags blocked routes and missing safety planning',
    () {
      final floor = FloorPlan(
        id: 'analysis-floor',
        levelNumber: 1,
        name: 'Floor 1',
        exitCount: 1,
        layoutCols: 3,
        layoutRows: 3,
        layoutCells: [
          LayoutCellType.corridor,
          LayoutCellType.wall,
          LayoutCellType.exit,
          LayoutCellType.wall,
          LayoutCellType.wall,
          LayoutCellType.wall,
          LayoutCellType.wall,
          LayoutCellType.wall,
          LayoutCellType.wall,
        ],
        markers: const [
          SafetyMarker(
            id: 'analysis-exit',
            category: SafetyCategory.exit,
            label: 'North Exit',
            location: 'Floor 1',
            row: 1,
            col: 3,
            isVerified: true,
          ),
        ],
      );
      final building = BuildingProfile(
        id: 'analysis-building',
        name: 'Analysis Building',
        type: 'Office',
        address: '1 Safety Way',
        floors: 1,
        maxOccupancy: 10,
        exitCount: 1,
        routeCount: 1,
        equipmentCount: 0,
        planStatus: PlanStatus.draft,
        notes: '',
        floorPlans: [floor],
        evacuationRoutes: const [
          EvacuationRoutePlan(
            id: 'blocked-route',
            floorId: 'analysis-floor',
            fromLocation: 'Room 101',
            exitMarkerId: 'analysis-exit',
            exitLabel: 'North Exit',
            startRow: 1,
            startCol: 1,
          ),
        ],
        updatedAt: DateTime(2026),
      );

      final issues = const EvacuationAnalysisService().analyze(building);

      expect(
        issues.map((issue) => issue.title),
        contains('Possible obstruction on a saved route'),
      );
      expect(
        issues.map((issue) => issue.title),
        contains('Assembly point is not mapped'),
      );
      expect(
        issues.map((issue) => issue.title),
        contains('No emergency scenario plans are saved'),
      );
    },
  );

  test('Theme and language preferences persist', () {
    const preferences = UserPreferences(
      darkMode: true,
      languageCode: 'ta',
      highContrastMap: true,
    );

    final restored = UserPreferences.fromJson(preferences.toJson());

    expect(restored.darkMode, isTrue);
    expect(restored.languageCode, 'ta');
    expect(restored.highContrastMap, isTrue);
    expect(
      UserPreferences.fromJson({'languageCode': 'unsupported'}).languageCode,
      'en',
    );
  });

  test('Emergency plans preserve their scenario and selected routes', () {
    const plan = EmergencyEvacuationPlan(
      id: 'plan-1',
      scenario: EmergencyScenario.gasLeakage,
      routeIds: ['route-1', 'route-2'],
    );

    final restored = EmergencyEvacuationPlan.fromJson(plan.toJson());

    expect(restored.scenario, EmergencyScenario.gasLeakage);
    expect(restored.routeIds, ['route-1', 'route-2']);
  });

  test('PDF report service generates a PDF document', () async {
    final buildings = await BuildingService().loadBuildings();
    final bytes = await PdfReportService().buildReport(buildings.first);

    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  testWidgets('Dashboard shows floor-wise exits and safety equipment', (
    tester,
  ) async {
    final building = BuildingProfile(
      id: 'dashboard-test-building',
      name: 'Dashboard Test Building',
      type: 'Office',
      address: 'Test',
      floors: 1,
      maxOccupancy: 20,
      exitCount: 1,
      routeCount: 0,
      equipmentCount: 1,
      planStatus: PlanStatus.draft,
      floorPlans: const [
        FloorPlan(
          id: 'dashboard-test-floor',
          levelNumber: 1,
          name: 'Ground / Floor 1',
          markers: [
            SafetyMarker(
              id: 'dashboard-test-exit',
              category: SafetyCategory.exit,
              label: 'Primary Exit',
              location: 'North Corridor',
            ),
            SafetyMarker(
              id: 'dashboard-test-extinguisher',
              category: SafetyCategory.extinguisher,
              label: 'ABC Fire Extinguisher',
              location: 'Main Hallway',
            ),
          ],
        ),
      ],
      updatedAt: DateTime(2026),
    );
    await tester.pumpWidget(
      EvacuationFlowApp(
        initialStage: AppStage.home,
        buildingService: _SeededBuildingService(building),
      ),
    );
    await tester.pumpAndSettle();

    final breakdown = find.text('Floor-wise exits & safety equipment').first;
    await tester.scrollUntilVisible(
      breakdown,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(breakdown);
    await tester.pumpAndSettle();

    expect(find.text('Ground / Floor 1'), findsOneWidget);
    expect(find.textContaining('Primary Exit'), findsOneWidget);
    expect(find.textContaining('ABC Fire Extinguisher'), findsOneWidget);
  });

  testWidgets('Splash transitions to onboarding on first launch', (
    tester,
  ) async {
    await tester.pumpWidget(
      const EvacuationFlowApp(splashDuration: Duration(milliseconds: 50)),
    );

    expect(find.text('Plan Safe. Evacuate Smart.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();

    expect(find.text('Organize Building Layouts'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('Onboarding leads to registration and home dashboard', (
    tester,
  ) async {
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

  testWidgets(
    'User can add a new building profile and view it in Buildings tab',
    (tester) async {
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
    },
  );

  testWidgets('User can apply an editable building template', (tester) async {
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
    await tester.tap(find.text('Add Building'));
    await tester.pumpAndSettle();

    expect(find.text('Sample Building Templates • Editable'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Template School');
    await tester.enterText(find.byType(TextFormField).at(1), '1 Learning Way');
    await tester.tap(find.text('School template'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(2))
          .controller!
          .text,
      '3',
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(5))
          .controller!
          .text,
      contains('Editable sample template'),
    );

    await tester.ensureVisible(find.text('Save Building Profile'));
    await tester.tap(find.text('Save Building Profile'));
    await tester.pumpAndSettle();

    final buildings = await BuildingService().loadBuildings();
    final building = buildings.singleWhere(
      (item) => item.name == 'Template School',
    );
    expect(building.type, 'School');
    expect(building.floorPlans, hasLength(3));
    expect(
      building.floorPlans.first.layoutStatusLabel,
      'Editable School Template',
    );
    expect(
      building.floorPlans.first.layoutCells,
      contains(LayoutCellType.room),
    );
  });

  testWidgets('Profile settings switch language and retain dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      const EvacuationFlowApp(initialStage: AppStage.home),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profile & Settings'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Language'),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamil').last);
    await tester.pumpAndSettle();

    expect(find.text('மொழி'), findsOneWidget);
    expect(find.text('முகப்பு'), findsOneWidget);
    await tester.tap(find.text('இருள் முறை'));
    await tester.pumpAndSettle();

    final preferences = await AuthService().loadPreferences();
    expect(preferences.languageCode, 'ta');
    expect(preferences.darkMode, isTrue);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('User can view, edit, and delete profile and preferences', (
    tester,
  ) async {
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

  testWidgets(
    'Building details page displays floor info and emergency safety details',
    (tester) async {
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
      await tester.scrollUntilVisible(
        find.text('Safety Protocols & Assembly Notes'),
        240,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Safety Protocols & Assembly Notes'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Floor Information (6)'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Floor Information (6)'), findsOneWidget);
    },
  );

  testWidgets('User can upload floor plan or create manual layout', (
    tester,
  ) async {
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

  testWidgets('Plans tab displays all building floors and evacuation plans', (
    tester,
  ) async {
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
    await tester.scrollUntilVisible(
      find.text('Floor 6'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Floor 6'), findsOneWidget);
  });

  testWidgets('User can create routes from different locations to exits', (
    tester,
  ) async {
    final cells = List<LayoutCellType>.filled(8 * 6, LayoutCellType.corridor);
    cells[7] = LayoutCellType.exit;
    cells[47] = LayoutCellType.exit;
    final floor = FloorPlan(
      id: 'route-test-floor',
      levelNumber: 1,
      name: 'Ground Floor',
      layoutCols: 8,
      layoutRows: 6,
      layoutCells: cells,
      markers: const [
        SafetyMarker(
          id: 'primary-exit',
          category: SafetyCategory.exit,
          label: 'Primary Exit',
          location: 'North',
          row: 1,
          col: 8,
          isVerified: true,
        ),
        SafetyMarker(
          id: 'secondary-exit',
          category: SafetyCategory.exit,
          label: 'Secondary Exit',
          location: 'South',
          row: 6,
          col: 8,
          isVerified: true,
        ),
      ],
    );
    final building = BuildingProfile(
      id: 'route-test-building',
      name: 'Route Test Building',
      type: 'Office',
      address: 'Test',
      floors: 1,
      maxOccupancy: 20,
      exitCount: 2,
      routeCount: 0,
      equipmentCount: 0,
      planStatus: PlanStatus.draft,
      floorPlans: [floor],
      updatedAt: DateTime(2026),
    );
    await tester.pumpWidget(
      EvacuationFlowApp(
        initialStage: AppStage.home,
        buildingService: _SeededBuildingService(building),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Routes'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Evacuation Routes'), findsOneWidget);
    await tester.tap(find.text('Create Route'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Room 203');
    final firstStart = find.byKey(const ValueKey('route-origin-2-2'));
    await tester.ensureVisible(firstStart);
    await tester.tap(firstStart);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create Route').last);
    await tester.tap(find.text('Create Route').last);
    await tester.pumpAndSettle();

    expect(find.text('Room 203'), findsOneWidget);
    expect(find.textContaining('Emergency exit: Primary Exit'), findsOneWidget);

    await tester.tap(find.text('Create Route'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'West Laboratory');
    final secondStart = find.byKey(const ValueKey('route-origin-3-3'));
    await tester.ensureVisible(secondStart);
    await tester.tap(secondStart);
    await tester.pumpAndSettle();

    final dropdowns = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(dropdowns.at(2));
    await tester.tap(dropdowns.at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Secondary Exit').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create Route').last);
    await tester.tap(find.text('Create Route').last);
    await tester.pumpAndSettle();

    expect(find.text('West Laboratory'), findsOneWidget);
    expect(
      find.textContaining('Emergency exit: Secondary Exit'),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Plans'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Emergency Scenario Plans'), findsOneWidget);
    final addPlanButton = find.widgetWithText(TextButton, 'Add Plan');
    final planScroll = find
        .ancestor(
          of: addPlanButton,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      addPlanButton,
      240,
      scrollable: planScroll,
    );
    await tester.tap(addPlanButton);
    await tester.pumpAndSettle();

    expect(find.text('Create Emergency Plan'), findsOneWidget);
    final routeCheckbox = find.byType(CheckboxListTile).first;
    await tester.ensureVisible(routeCheckbox);
    await tester.tap(routeCheckbox);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create Plan'));
    await tester.tap(find.text('Create Plan'));
    await tester.pumpAndSettle();

    expect(find.text('Fire Evacuation Plan'), findsOneWidget);
    expect(find.textContaining('Selected route: Room 203'), findsOneWidget);
    expect(
      find.textContaining('Alternative exits: Secondary Exit'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Designated assembly point(s): Not designated'),
      findsOneWidget,
    );

    await tester.tap(find.text('Plan History'));
    await tester.pumpAndSettle();

    expect(find.text('Evacuation Plan History'), findsOneWidget);
    final savedVersion = find.byType(ExpansionTile).first;
    await tester.tap(savedVersion);
    await tester.pumpAndSettle();
    expect(find.text('Fire Evacuation Plan'), findsOneWidget);
    expect(find.textContaining('Room 203 → Primary Exit'), findsOneWidget);
  });

  testWidgets('Emergency Exit Management adds, edits, and deletes markers', (
    tester,
  ) async {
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
