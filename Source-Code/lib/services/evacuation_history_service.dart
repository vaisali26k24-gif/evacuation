import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/building_profile.dart';
import '../models/evacuation_plan_history_entry.dart';

class EvacuationHistoryService {
  static const _historyKey = 'evacuation_flow_plan_history';

  Future<List<EvacuationPlanHistoryEntry>> loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(EvacuationPlanHistoryEntry.fromJson)
        .toList()
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
  }

  Future<void> recordBuilding(BuildingProfile building) async {
    final entries = await loadEntries();
    entries.insert(
      0,
      EvacuationPlanHistoryEntry(
        id: 'history-${DateTime.now().microsecondsSinceEpoch}',
        savedAt: DateTime.now(),
        building: building,
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
  }
}
