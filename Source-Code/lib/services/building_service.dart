import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/building_profile.dart';

class BuildingService {
  static const _buildingsKey = 'evacuation_flow_buildings';

  Future<List<BuildingProfile>> loadBuildings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_buildingsKey);
    if (raw == null) {
      final defaults = _defaultBuildings();
      await saveBuildings(defaults);
      return defaults;
    }
    if (raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(BuildingProfile.fromJson)
        .toList();
  }

  Future<void> saveBuildings(List<BuildingProfile> buildings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _buildingsKey,
      jsonEncode(buildings.map((b) => b.toJson()).toList()),
    );
  }

  Future<void> clearAllBuildings() async {
    await saveBuildings([]);
  }

  List<BuildingProfile> _defaultBuildings() {
    final now = DateTime.now();
    return [
      BuildingProfile(
        id: 'bld-1',
        name: 'Main Corporate Tower',
        type: 'Office',
        address: '420 Civic Center Blvd',
        floors: 6,
        maxOccupancy: 320,
        exitCount: 5,
        routeCount: 4,
        equipmentCount: 10,
        planStatus: PlanStatus.verified,
        notes: 'North & South fire-rated stairwells; assembly at Plaza A.',
        updatedAt: now,
      ),
      BuildingProfile(
        id: 'bld-2',
        name: 'East Wing Research Lab',
        type: 'Laboratory',
        address: '18 Innovation Way',
        floors: 3,
        maxOccupancy: 140,
        exitCount: 4,
        routeCount: 2,
        equipmentCount: 5,
        planStatus: PlanStatus.verified,
        notes: 'Chemical shutoff valves near Exit 2; eyewash stations mapped.',
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      BuildingProfile(
        id: 'bld-3',
        name: 'Logistics Warehouse B',
        type: 'Warehouse',
        address: '95 Harbor Industrial Rd',
        floors: 2,
        maxOccupancy: 85,
        exitCount: 3,
        routeCount: 2,
        equipmentCount: 3,
        planStatus: PlanStatus.needsReview,
        notes: 'Verify loading bay secondary exit signage.',
        updatedAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }
}
