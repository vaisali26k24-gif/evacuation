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
  corridor('Corridor'),
  exit('Exit'),
  stairs('Stairs'),
  extinguisher('Extinguisher'),
  firstAid('First Aid'),
  fireAlarm('Fire Alarm'),
  assemblyPoint('Assembly');

  const LayoutCellType(this.label);
  final String label;

  SafetyCategory? get toSafetyCategory => switch (this) {
        LayoutCellType.exit => SafetyCategory.exit,
        LayoutCellType.stairs => SafetyCategory.stairs,
        LayoutCellType.extinguisher => SafetyCategory.extinguisher,
        LayoutCellType.firstAid => SafetyCategory.firstAid,
        LayoutCellType.fireAlarm => SafetyCategory.fireAlarm,
        LayoutCellType.assemblyPoint => SafetyCategory.assemblyPoint,
        _ => null,
      };

  static LayoutCellType fromSafetyCategory(SafetyCategory category) => switch (category) {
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
  });

  final String id;
  final SafetyCategory category;
  final String label;
  final String location;
  final int? row;
  final int? col;
  final String notes;

  SafetyMarker copyWith({
    String? id,
    SafetyCategory? category,
    String? label,
    String? location,
    int? row,
    int? col,
    String? notes,
  }) {
    return SafetyMarker(
      id: id ?? this.id,
      category: category ?? this.category,
      label: label ?? this.label,
      location: location ?? this.location,
      row: row ?? this.row,
      col: col ?? this.col,
      notes: notes ?? this.notes,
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
      };

  factory SafetyMarker.fromJson(Map<String, dynamic> json) => SafetyMarker(
        id: (json['id'] as String?) ?? '',
        category: SafetyCategory.fromName(json['category'] as String?),
        label: (json['label'] as String?) ?? '',
        location: (json['location'] as String?) ?? '',
        row: json['row'] as int?,
        col: json['col'] as int?,
        notes: (json['notes'] as String?) ?? '',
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

  List<SafetyMarker> get detectedExits => resolvedMarkers
      .where((m) => m.category == SafetyCategory.exit)
      .toList();

  String get layoutStatusLabel {
    if (hasUploadedPlan && hasManualLayout) return 'Uploaded + Manual';
    if (hasUploadedPlan) return 'Uploaded: $uploadedPlanName';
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
      uploadedPlanName: clearUploadedPlan ? null : (uploadedPlanName ?? this.uploadedPlanName),
      uploadedPlanSource: clearUploadedPlan ? null : (uploadedPlanSource ?? this.uploadedPlanSource),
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
        zoneSummary: level == 1 ? 'Main Lobby, Reception' : 'Offices & Corridors',
        exitCount: 2,
        equipmentCount: 2,
      );
    });
  }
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
  final DateTime updatedAt;

  List<FloorPlan> get resolvedFloors =>
      floorPlans.isNotEmpty ? floorPlans : FloorPlan.generateDefaults(floors, id);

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
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory BuildingProfile.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?) ?? '';
    final floorsCount = (json['floors'] as int?) ?? 1;
    final rawFloors = json['floorPlans'] as List<dynamic>?;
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
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
