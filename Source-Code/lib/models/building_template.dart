import 'building_profile.dart';

class BuildingTemplate {
  const BuildingTemplate({
    required this.name,
    required this.buildingType,
    required this.floorCount,
    required this.occupancy,
    required this.exitsPerFloor,
    required this.zoneSummary,
    required this.roomCells,
    required this.emergencyNotes,
  });

  final String name;
  final String buildingType;
  final int floorCount;
  final int occupancy;
  final int exitsPerFloor;
  final String zoneSummary;
  final List<int> roomCells;
  final String emergencyNotes;

  static const available = <BuildingTemplate>[
    BuildingTemplate(
      name: 'Apartment',
      buildingType: 'Residential',
      floorCount: 5,
      occupancy: 120,
      exitsPerFloor: 2,
      zoneSummary: 'Residential units, shared corridor and stairwells',
      roomCells: [10, 11, 18, 19, 26, 27, 34, 35],
      emergencyNotes:
          'Editable sample template: verify unit locations, exit access and '
          'the outdoor assembly point before use.',
    ),
    BuildingTemplate(
      name: 'School',
      buildingType: 'School',
      floorCount: 3,
      occupancy: 500,
      exitsPerFloor: 2,
      zoneSummary: 'Classrooms, shared corridor and stairwells',
      roomCells: [10, 11, 12, 13, 26, 27, 28, 29],
      emergencyNotes:
          'Editable sample template: verify classrooms, supervised routes '
          'and the outdoor assembly point before use.',
    ),
    BuildingTemplate(
      name: 'College',
      buildingType: 'College',
      floorCount: 5,
      occupancy: 1200,
      exitsPerFloor: 2,
      zoneSummary: 'Teaching rooms, labs, shared corridor and stairwells',
      roomCells: [10, 11, 12, 13, 18, 19, 21, 22, 26, 27],
      emergencyNotes:
          'Editable sample template: verify lecture rooms, laboratories and '
          'the outdoor assembly point before use.',
    ),
    BuildingTemplate(
      name: 'Hospital',
      buildingType: 'Hospital',
      floorCount: 6,
      occupancy: 300,
      exitsPerFloor: 2,
      zoneSummary: 'Patient rooms, shared corridor and protected stairwells',
      roomCells: [10, 11, 18, 19, 21, 22, 26, 27, 34, 35],
      emergencyNotes:
          'Editable sample template: verify patient areas, accessible routes '
          'and the outdoor assembly point before use.',
    ),
    BuildingTemplate(
      name: 'Office Building',
      buildingType: 'Office',
      floorCount: 6,
      occupancy: 320,
      exitsPerFloor: 2,
      zoneSummary: 'Work areas, shared corridor and stairwells',
      roomCells: [10, 11, 12, 18, 19, 21, 22, 26, 27, 28, 34, 35],
      emergencyNotes:
          'Editable sample template: verify work areas, exit access and the '
          'outdoor assembly point before use.',
    ),
  ];

  int get totalExits => floorCount * exitsPerFloor;

  List<FloorPlan> createFloorPlans(String buildingId, int count) {
    return List<FloorPlan>.generate(count, (index) {
      final level = index + 1;
      final floorId = '$buildingId-floor-$level';
      final cells = List<LayoutCellType>.filled(48, LayoutCellType.corridor);

      for (var col = 0; col < 8; col++) {
        cells[col] = LayoutCellType.wall;
        cells[40 + col] = LayoutCellType.wall;
      }
      for (var row = 0; row < 6; row++) {
        cells[row * 8] = LayoutCellType.wall;
        cells[row * 8 + 7] = LayoutCellType.wall;
      }
      cells[16] = LayoutCellType.exit;
      cells[31] = LayoutCellType.exit;
      cells[9] = LayoutCellType.stairs;
      cells[30] = LayoutCellType.stairs;
      cells[14] = LayoutCellType.firstAid;
      cells[38] = LayoutCellType.extinguisher;
      cells[33] = LayoutCellType.fireAlarm;
      cells[20] = LayoutCellType.assemblyPoint;
      for (final cell in roomCells) {
        cells[cell] = LayoutCellType.room;
      }

      final name = level == 1 ? 'Ground Floor' : 'Floor $level';
      final markers = <SafetyMarker>[];
      for (var i = 0; i < cells.length; i++) {
        final category = cells[i].toSafetyCategory;
        if (category == null) continue;
        final row = (i ~/ 8) + 1;
        final col = (i % 8) + 1;
        markers.add(
          SafetyMarker(
            id: '$floorId-grid-$row-$col',
            category: category,
            label: '${category.label} (R$row, C$col)',
            location: '$name • Row $row, Col $col',
            row: row,
            col: col,
          ),
        );
      }

      return FloorPlan(
        id: floorId,
        levelNumber: level,
        name: name,
        zoneSummary: zoneSummary,
        exitCount: exitsPerFloor,
        equipmentCount:
            markers.where((marker) => marker.category != SafetyCategory.exit).length,
        layoutTemplateName: nameForLabel,
        layoutCols: 8,
        layoutRows: 6,
        layoutCells: cells,
        markers: markers,
      );
    });
  }

  String get nameForLabel => name == 'Office Building' ? 'Office' : name;
}
