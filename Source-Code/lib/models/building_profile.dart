enum PlanStatus {
  verified('Verified'),
  needsReview('Needs Review'),
  draft('Draft');

  const PlanStatus(this.label);
  final String label;

  static PlanStatus fromName(String? value) {
    return PlanStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => PlanStatus.draft,
    );
  }
}

enum EmergencyScenario {
  fire('Fire'),
  earthquake('Earthquake'),
  gasLeakage('Gas Leakage');

  const EmergencyScenario(this.label);
  final String label;

  static EmergencyScenario fromName(String? value) {
    return EmergencyScenario.values.firstWhere(
      (scenario) => scenario.name == value,
      orElse: () => EmergencyScenario.fire,
    );
  }

  List<String> get instructions => switch (this) {
    EmergencyScenario.fire => const [
      'Use marked stairs; do not use elevators.',
      'Stay low under smoke and use an alternative exit if the designated route is blocked.',
      'Proceed to the assembly point and wait for instructions.',
    ],
    EmergencyScenario.earthquake => const [
      'During shaking, Drop, Cover, and Hold On; evacuate after shaking stops.',
      'Avoid damaged areas and elevators; use marked stairs and exits.',
      'Proceed to the assembly point and report missing people.',
    ],
    EmergencyScenario.gasLeakage => const [
      'Avoid flames and electrical switches; leave the suspected leak area.',
      'Use an exit away from the leak when known and alert responders from outside.',
      'Proceed to the assembly point and do not re-enter until cleared.',
    ],
  };
}

enum SafetyCategory {
  exit('Emergency Exit'),
  stairs('Staircase'),
  extinguisher('Fire Extinguisher'),
  firstAid('First Aid Kit'),
  fireAlarm('Fire Alarm'),
  assemblyPoint('Assembly Point');

  const SafetyCategory(this.label);
  final String label;

  static SafetyCategory fromName(String? value) {
    return SafetyCategory.values.firstWhere(
      (category) => category.name == value,
      orElse: () => SafetyCategory.exit,
    );
  }
}

enum LayoutCellType {
  empty('Clear'),
  wall('Wall'),
  blocked('Blocked'),
  locked('Locked'),
  hazard('Unsafe Area'),
  room('Room'),
  corridor('Corridor'),
  exit('Exit'),
  stairs('Stairs'),
  extinguisher('Extinguisher'),
  firstAid('First Aid'),
  fireAlarm('Fire Alarm'),
  assemblyPoint('Assembly');

  const LayoutCellType(this.label);
  final String label;

  bool isPassable({bool accessibleOnly = false}) => switch (this) {
    LayoutCellType.empty ||
    LayoutCellType.wall ||
    LayoutCellType.blocked ||
    LayoutCellType.locked ||
    LayoutCellType.hazard => false,
    LayoutCellType.stairs => !accessibleOnly,
    _ => true,
  };

  SafetyCategory? get toSafetyCategory => switch (this) {
    LayoutCellType.exit => SafetyCategory.exit,
    LayoutCellType.stairs => SafetyCategory.stairs,
    LayoutCellType.extinguisher => SafetyCategory.extinguisher,
    LayoutCellType.firstAid => SafetyCategory.firstAid,
    LayoutCellType.fireAlarm => SafetyCategory.fireAlarm,
    LayoutCellType.assemblyPoint => SafetyCategory.assemblyPoint,
    _ => null,
  };

  static LayoutCellType fromSafetyCategory(SafetyCategory category) =>
      switch (category) {
        SafetyCategory.exit => LayoutCellType.exit,
        SafetyCategory.stairs => LayoutCellType.stairs,
        SafetyCategory.extinguisher => LayoutCellType.extinguisher,
        SafetyCategory.firstAid => LayoutCellType.firstAid,
        SafetyCategory.fireAlarm => LayoutCellType.fireAlarm,
        SafetyCategory.assemblyPoint => LayoutCellType.assemblyPoint,
      };

  static LayoutCellType fromName(String? value) {
    return LayoutCellType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => LayoutCellType.empty,
    );
  }
}

class SafetyMarker {
  const SafetyMarker({
    required this.id,
    required this.category,
    required this.label,
    required this.location,
    this.row,
    this.col,
    this.notes = '',
    this.isVerified = false,
  });

  final String id;
  final SafetyCategory category;
  final String label;
  final String location;
  final int? row;
  final int? col;
  final String notes;
  final bool isVerified;

  SafetyMarker copyWith({
    String? id,
    SafetyCategory? category,
    String? label,
    String? location,
    int? row,
    int? col,
    String? notes,
    bool? isVerified,
  }) {
    return SafetyMarker(
      id: id ?? this.id,
      category: category ?? this.category,
      label: label ?? this.label,
      location: location ?? this.location,
      row: row ?? this.row,
      col: col ?? this.col,
      notes: notes ?? this.notes,
      isVerified: isVerified ?? this.isVerified,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category.name,
    'label': label,
    'location': location,
    'row': row,
    'col': col,
    'notes': notes,
    'isVerified': isVerified,
  };

  factory SafetyMarker.fromJson(Map<String, dynamic> json) => SafetyMarker(
    id: (json['id'] as String?) ?? '',
    category: SafetyCategory.fromName(json['category'] as String?),
    label: (json['label'] as String?) ?? '',
    location: (json['location'] as String?) ?? '',
    row: json['row'] as int?,
    col: json['col'] as int?,
    notes: (json['notes'] as String?) ?? '',
    isVerified: (json['isVerified'] as bool?) ?? false,
  );
}

class FloorPlan {
  const FloorPlan({
    required this.id,
    required this.levelNumber,
    required this.name,
    this.zoneSummary = '',
    this.exitCount = 2,
    this.equipmentCount = 2,
    this.uploadedPlanName,
    this.uploadedPlanSource,
    this.layoutTemplateName,
    this.layoutCols = 8,
    this.layoutRows = 6,
    this.layoutCells = const [],
    this.markers = const [],
  });

  final String id;
  final int levelNumber;
  final String name;
  final String zoneSummary;
  final int exitCount;
  final int equipmentCount;
  final String? uploadedPlanName;
  final String? uploadedPlanSource;
  final String? layoutTemplateName;
  final int layoutCols;
  final int layoutRows;
  final List<LayoutCellType> layoutCells;
  final List<SafetyMarker> markers;

  bool get hasUploadedPlan =>
      uploadedPlanName != null && uploadedPlanName!.trim().isNotEmpty;

  bool get hasManualLayout =>
      layoutCells.any((cell) => cell != LayoutCellType.empty);

  List<SafetyMarker> get resolvedMarkers {
    if (markers.isNotEmpty) return markers;
    return [
      SafetyMarker(
        id: '$id-mk-1',
        category: SafetyCategory.exit,
        label: 'Primary Exit',
        location: '$name • North Corridor',
      ),
      SafetyMarker(
        id: '$id-mk-2',
        category: SafetyCategory.exit,
        label: 'Secondary Exit',
        location: '$name • South Stairwell',
      ),
      SafetyMarker(
        id: '$id-mk-3',
        category: SafetyCategory.extinguisher,
        label: 'ABC Fire Extinguisher',
        location: '$name • Main Hallway',
      ),
    ];
  }

  List<SafetyMarker> get detectedExits =>
      resolvedMarkers.where((m) => m.category == SafetyCategory.exit).toList();
  List<SafetyMarker> get verifiedExits =>
      detectedExits.where((marker) => marker.isVerified).toList();

  String get layoutStatusLabel {
    if (hasUploadedPlan && hasManualLayout) {
      return layoutTemplateName == null
          ? 'Uploaded + Manual'
          : 'Uploaded + $layoutTemplateName Template';
    }
    if (hasUploadedPlan) return 'Uploaded: $uploadedPlanName';
    if (hasManualLayout && layoutTemplateName != null) {
      return 'Editable $layoutTemplateName Template';
    }
    if (hasManualLayout) return 'Manual Layout';
    return 'No layout yet';
  }

  String get badgeLabel {
    if (levelNumber == 0) return 'G';
    if (levelNumber < 0) return 'B${levelNumber.abs()}';
    return 'F$levelNumber';
  }

  FloorPlan copyWith({
    String? id,
    int? levelNumber,
    String? name,
    String? zoneSummary,
    int? exitCount,
    int? equipmentCount,
    String? uploadedPlanName,
    String? uploadedPlanSource,
    String? layoutTemplateName,
    bool clearUploadedPlan = false,
    int? layoutCols,
    int? layoutRows,
    List<LayoutCellType>? layoutCells,
    List<SafetyMarker>? markers,
  }) {
    return FloorPlan(
      id: id ?? this.id,
      levelNumber: levelNumber ?? this.levelNumber,
      name: name ?? this.name,
      zoneSummary: zoneSummary ?? this.zoneSummary,
      exitCount: exitCount ?? this.exitCount,
      equipmentCount: equipmentCount ?? this.equipmentCount,
      uploadedPlanName: clearUploadedPlan
          ? null
          : (uploadedPlanName ?? this.uploadedPlanName),
      uploadedPlanSource: clearUploadedPlan
          ? null
          : (uploadedPlanSource ?? this.uploadedPlanSource),
      layoutTemplateName: layoutTemplateName ?? this.layoutTemplateName,
      layoutCols: layoutCols ?? this.layoutCols,
      layoutRows: layoutRows ?? this.layoutRows,
      layoutCells: layoutCells ?? this.layoutCells,
      markers: markers ?? this.markers,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'levelNumber': levelNumber,
    'name': name,
    'zoneSummary': zoneSummary,
    'exitCount': exitCount,
    'equipmentCount': equipmentCount,
    'uploadedPlanName': uploadedPlanName,
    'uploadedPlanSource': uploadedPlanSource,
    'layoutTemplateName': layoutTemplateName,
    'layoutCols': layoutCols,
    'layoutRows': layoutRows,
    'layoutCells': layoutCells.map((c) => c.name).toList(),
    'markers': resolvedMarkers.map((m) => m.toJson()).toList(),
  };

  factory FloorPlan.fromJson(Map<String, dynamic> json) {
    final rawCells = json['layoutCells'] as List<dynamic>?;
    final rawMarkers = json['markers'] as List<dynamic>?;
    return FloorPlan(
      id: (json['id'] as String?) ?? '',
      levelNumber: (json['levelNumber'] as int?) ?? 1,
      name: (json['name'] as String?) ?? 'Floor 1',
      zoneSummary: (json['zoneSummary'] as String?) ?? '',
      exitCount: (json['exitCount'] as int?) ?? 2,
      equipmentCount: (json['equipmentCount'] as int?) ?? 2,
      uploadedPlanName: json['uploadedPlanName'] as String?,
      uploadedPlanSource: json['uploadedPlanSource'] as String?,
      layoutTemplateName: json['layoutTemplateName'] as String?,
      layoutCols: (json['layoutCols'] as int?) ?? 8,
      layoutRows: (json['layoutRows'] as int?) ?? 6,
      layoutCells: rawCells == null
          ? const []
          : rawCells.map((c) => LayoutCellType.fromName(c as String?)).toList(),
      markers: rawMarkers == null
          ? const []
          : rawMarkers
                .whereType<Map<String, dynamic>>()
                .map(SafetyMarker.fromJson)
                .toList(),
    );
  }

  static List<FloorPlan> generateDefaults(int count, String buildingId) {
    final safeCount = count < 1 ? 1 : count;
    return List.generate(safeCount, (index) {
      final level = index + 1;
      return FloorPlan(
        id: '$buildingId-fl-$level',
        levelNumber: level,
        name: level == 1 ? 'Ground / Floor 1' : 'Floor $level',
        zoneSummary: level == 1
            ? 'Main Lobby, Reception'
            : 'Offices & Corridors',
        exitCount: 2,
        equipmentCount: 2,
      );
    });
  }
}

class EvacuationRoutePlan {
  const EvacuationRoutePlan({
    required this.id,
    required this.floorId,
    required this.fromLocation,
    required this.exitMarkerId,
    required this.exitLabel,
    this.startRow,
    this.startCol,
    this.accessible = false,
  });

  final String id;
  final String floorId;
  final String fromLocation;
  final String exitMarkerId;
  final String exitLabel;
  final int? startRow;
  final int? startCol;
  final bool accessible;

  SafetyMarker? findExitOnFloor(FloorPlan floor) {
    return floor.verifiedExits
        .where((exit) => exit.id == exitMarkerId)
        .firstOrNull;
  }

  List<int>? findPathOnFloor(FloorPlan floor, {bool accessibleOnly = false}) {
    final cols = floor.layoutCols;
    final rows = floor.layoutRows;
    final total = cols * rows;
    final destination = findExitOnFloor(floor);
    final originRow = startRow;
    final originCol = startCol;
    final destinationRow = destination?.row;
    final destinationCol = destination?.col;

    if (cols <= 0 ||
        rows <= 0 ||
        destination == null ||
        originRow == null ||
        originCol == null ||
        destinationRow == null ||
        destinationCol == null ||
        originRow < 1 ||
        originRow > rows ||
        originCol < 1 ||
        originCol > cols ||
        destinationRow < 1 ||
        destinationRow > rows ||
        destinationCol < 1 ||
        destinationCol > cols) {
      return null;
    }

    if (!destination.isVerified || floor.layoutCells.length != total) {
      return null;
    }
    final cells = floor.layoutCells;
    final start = (originRow - 1) * cols + originCol - 1;
    final goal = (destinationRow - 1) * cols + destinationCol - 1;
    final avoidStairs = accessibleOnly || accessible;
    if (start == goal ||
        cells[start] == LayoutCellType.exit ||
        !cells[start].isPassable(accessibleOnly: avoidStairs) ||
        cells[goal] != LayoutCellType.exit) {
      return null;
    }

    final previous = List<int?>.filled(total, null);
    final visited = List<bool>.filled(total, false);
    final queue = <int>[start];
    visited[start] = true;

    for (var head = 0; head < queue.length && !visited[goal]; head++) {
      final current = queue[head];
      final row = current ~/ cols;
      final col = current % cols;
      final neighbors = <int>[
        if (row > 0) current - cols,
        if (row < rows - 1) current + cols,
        if (col > 0) current - 1,
        if (col < cols - 1) current + 1,
      ];

      for (final neighbor in neighbors) {
        if (visited[neighbor] ||
            (cells[neighbor] == LayoutCellType.exit && neighbor != goal) ||
            !cells[neighbor].isPassable(accessibleOnly: avoidStairs)) {
          continue;
        }
        visited[neighbor] = true;
        previous[neighbor] = current;
        queue.add(neighbor);
      }
    }

    if (!visited[goal]) return null;
    final path = <int>[];
    for (int? cell = goal; cell != null; cell = previous[cell]) {
      path.add(cell);
    }
    return path.reversed.toList();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'floorId': floorId,
    'fromLocation': fromLocation,
    'exitMarkerId': exitMarkerId,
    'exitLabel': exitLabel,
    'startRow': startRow,
    'startCol': startCol,
    'accessible': accessible,
  };

  factory EvacuationRoutePlan.fromJson(Map<String, dynamic> json) =>
      EvacuationRoutePlan(
        id: (json['id'] as String?) ?? '',
        floorId: (json['floorId'] as String?) ?? '',
        fromLocation: (json['fromLocation'] as String?) ?? '',
        exitMarkerId: (json['exitMarkerId'] as String?) ?? '',
        exitLabel: (json['exitLabel'] as String?) ?? '',
        startRow: json['startRow'] as int?,
        startCol: json['startCol'] as int?,
        accessible: (json['accessible'] as bool?) ?? false,
      );
}

class EmergencyEvacuationPlan {
  const EmergencyEvacuationPlan({
    required this.id,
    required this.scenario,
    required this.routeIds,
  });

  final String id;
  final EmergencyScenario scenario;
  final List<String> routeIds;

  EmergencyEvacuationPlan copyWith({
    String? id,
    EmergencyScenario? scenario,
    List<String>? routeIds,
  }) {
    return EmergencyEvacuationPlan(
      id: id ?? this.id,
      scenario: scenario ?? this.scenario,
      routeIds: routeIds ?? this.routeIds,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'scenario': scenario.name,
    'routeIds': routeIds,
  };

  factory EmergencyEvacuationPlan.fromJson(Map<String, dynamic> json) =>
      EmergencyEvacuationPlan(
        id: (json['id'] as String?) ?? '',
        scenario: EmergencyScenario.fromName(json['scenario'] as String?),
        routeIds:
            (json['routeIds'] as List<dynamic>?)
                ?.whereType<String>()
                .toList() ??
            const [],
      );
}

class BuildingProfile {
  const BuildingProfile({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.floors,
    required this.maxOccupancy,
    required this.exitCount,
    required this.routeCount,
    required this.equipmentCount,
    required this.planStatus,
    this.notes = '',
    this.floorPlans = const [],
    this.evacuationRoutes = const [],
    this.emergencyPlans = const [],
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String type;
  final String address;
  final int floors;
  final int maxOccupancy;
  final int exitCount;
  final int routeCount;
  final int equipmentCount;
  final PlanStatus planStatus;
  final String notes;
  final List<FloorPlan> floorPlans;
  final List<EvacuationRoutePlan> evacuationRoutes;
  final List<EmergencyEvacuationPlan> emergencyPlans;
  final DateTime updatedAt;

  List<FloorPlan> get resolvedFloors => floorPlans.isNotEmpty
      ? floorPlans
      : FloorPlan.generateDefaults(floors, id);

  BuildingProfile copyWith({
    String? id,
    String? name,
    String? type,
    String? address,
    int? floors,
    int? maxOccupancy,
    int? exitCount,
    int? routeCount,
    int? equipmentCount,
    PlanStatus? planStatus,
    String? notes,
    List<FloorPlan>? floorPlans,
    List<EvacuationRoutePlan>? evacuationRoutes,
    List<EmergencyEvacuationPlan>? emergencyPlans,
    DateTime? updatedAt,
  }) {
    return BuildingProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      address: address ?? this.address,
      floors: floors ?? this.floors,
      maxOccupancy: maxOccupancy ?? this.maxOccupancy,
      exitCount: exitCount ?? this.exitCount,
      routeCount: routeCount ?? this.routeCount,
      equipmentCount: equipmentCount ?? this.equipmentCount,
      planStatus: planStatus ?? this.planStatus,
      notes: notes ?? this.notes,
      floorPlans: floorPlans ?? this.floorPlans,
      evacuationRoutes: evacuationRoutes ?? this.evacuationRoutes,
      emergencyPlans: emergencyPlans ?? this.emergencyPlans,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'address': address,
    'floors': floors,
    'maxOccupancy': maxOccupancy,
    'exitCount': exitCount,
    'routeCount': routeCount,
    'equipmentCount': equipmentCount,
    'planStatus': planStatus.name,
    'notes': notes,
    'floorPlans': resolvedFloors.map((f) => f.toJson()).toList(),
    'evacuationRoutes': evacuationRoutes
        .map((route) => route.toJson())
        .toList(),
    'emergencyPlans': emergencyPlans.map((plan) => plan.toJson()).toList(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory BuildingProfile.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?) ?? '';
    final floorsCount = (json['floors'] as int?) ?? 1;
    final rawFloors = json['floorPlans'] as List<dynamic>?;
    final rawRoutes = json['evacuationRoutes'] as List<dynamic>?;
    final rawEmergencyPlans = json['emergencyPlans'] as List<dynamic>?;
    final parsedFloors = rawFloors == null
        ? FloorPlan.generateDefaults(floorsCount, id)
        : rawFloors
              .whereType<Map<String, dynamic>>()
              .map(FloorPlan.fromJson)
              .toList();

    return BuildingProfile(
      id: id,
      name: (json['name'] as String?) ?? '',
      type: (json['type'] as String?) ?? 'Office',
      address: (json['address'] as String?) ?? '',
      floors: parsedFloors.isNotEmpty ? parsedFloors.length : floorsCount,
      maxOccupancy: (json['maxOccupancy'] as int?) ?? 50,
      exitCount: (json['exitCount'] as int?) ?? 2,
      routeCount: (json['routeCount'] as int?) ?? 1,
      equipmentCount: (json['equipmentCount'] as int?) ?? 2,
      planStatus: PlanStatus.fromName(json['planStatus'] as String?),
      notes: (json['notes'] as String?) ?? '',
      floorPlans: parsedFloors,
      evacuationRoutes: rawRoutes == null
          ? const []
          : rawRoutes
                .whereType<Map<String, dynamic>>()
                .map(EvacuationRoutePlan.fromJson)
                .toList(),
      emergencyPlans: rawEmergencyPlans == null
          ? const []
          : rawEmergencyPlans
                .whereType<Map<String, dynamic>>()
                .map(EmergencyEvacuationPlan.fromJson)
                .toList(),
      updatedAt:
          DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
