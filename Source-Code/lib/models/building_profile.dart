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
  final DateTime updatedAt;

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
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory BuildingProfile.fromJson(Map<String, dynamic> json) => BuildingProfile(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        type: (json['type'] as String?) ?? 'Office',
        address: (json['address'] as String?) ?? '',
        floors: (json['floors'] as int?) ?? 1,
        maxOccupancy: (json['maxOccupancy'] as int?) ?? 50,
        exitCount: (json['exitCount'] as int?) ?? 2,
        routeCount: (json['routeCount'] as int?) ?? 1,
        equipmentCount: (json['equipmentCount'] as int?) ?? 2,
        planStatus: PlanStatus.fromName(json['planStatus'] as String?),
        notes: (json['notes'] as String?) ?? '',
        updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? DateTime.now(),
      );
}
