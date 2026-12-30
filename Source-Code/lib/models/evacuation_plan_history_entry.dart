import 'building_profile.dart';

class EvacuationPlanHistoryEntry {
  const EvacuationPlanHistoryEntry({
    required this.id,
    required this.savedAt,
    required this.building,
  });

  final String id;
  final DateTime savedAt;
  final BuildingProfile building;

  Map<String, dynamic> toJson() => {
    'id': id,
    'savedAt': savedAt.toIso8601String(),
    'building': building.toJson(),
  };

  factory EvacuationPlanHistoryEntry.fromJson(Map<String, dynamic> json) {
    final building = json['building'];
    if (building is! Map<String, dynamic>) {
      throw const FormatException('History entry is missing its building snapshot.');
    }
    final savedAt = DateTime.tryParse((json['savedAt'] as String?) ?? '');
    if (savedAt == null) {
      throw const FormatException('History entry has an invalid saved timestamp.');
    }
    return EvacuationPlanHistoryEntry(
      id: (json['id'] as String?) ?? '',
      savedAt: savedAt,
      building: BuildingProfile.fromJson(building),
    );
  }
}
