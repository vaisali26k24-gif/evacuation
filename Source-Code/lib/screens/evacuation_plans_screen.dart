import 'package:material_ui/material_ui.dart';

import '../models/building_profile.dart';
import '../theme/app_theme.dart';
import 'floor_layout_screen.dart';

class EvacuationPlansScreen extends StatefulWidget {
  const EvacuationPlansScreen({
    super.key,
    required this.buildings,
    required this.onUpdateBuilding,
  });

  final List<BuildingProfile> buildings;
  final ValueChanged<BuildingProfile> onUpdateBuilding;

  @override
  State<EvacuationPlansScreen> createState() => _EvacuationPlansScreenState();
}

class _EvacuationPlansScreenState extends State<EvacuationPlansScreen> {
  String? _selectedBuildingId;

  Future<void> _openFloorPlan(BuildingProfile building, FloorPlan floor) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FloorLayoutScreen(
          buildingName: building.name,
          floor: floor,
          onSaveFloor: (savedFloor) {
            final updatedFloors = building.resolvedFloors
                .map((f) => f.id == savedFloor.id ? savedFloor : f)
                .toList();
            widget.onUpdateBuilding(
              building.copyWith(
                floorPlans: updatedFloors,
                updatedAt: DateTime.now(),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleBuildings = _selectedBuildingId == null
        ? widget.buildings
        : widget.buildings.where((b) => b.id == _selectedBuildingId).toList();

    final totalFloors = visibleBuildings.fold<int>(
      0,
      (sum, b) => sum + b.resolvedFloors.length,
    );
    final configuredFloors = visibleBuildings.fold<int>(
      0,
      (sum, b) =>
          sum +
          b.resolvedFloors
              .where((f) => f.hasManualLayout || f.hasUploadedPlan)
              .length,
    );

    return Scaffold(
      backgroundColor: AppColors.lightGrey,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Text(
              'Floor Evacuation Plans',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.slateText,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'View every building floor alongside its evacuation plan, exits, and layout.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedText,
                  ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.softBlue,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.layers_rounded, color: AppColors.modernBlue),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$totalFloors Total Floors • ${visibleBuildings.length} Buildings',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.slateText,
                            ),
                          ),
                          Text(
                            '$configuredFloors floors with custom layout or uploaded plan',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (widget.buildings.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All Buildings'),
                      selected: _selectedBuildingId == null,
                      onSelected: (_) => setState(() => _selectedBuildingId = null),
                    ),
                    const SizedBox(width: 8),
                    ...widget.buildings.map(
                      (b) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(b.name),
                          selected: _selectedBuildingId == b.id,
                          onSelected: (_) => setState(
                            () => _selectedBuildingId =
                                _selectedBuildingId == b.id ? null : b.id,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            if (visibleBuildings.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No buildings available. Add a building profile to view floor evacuation plans.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                ),
              )
            else
              ...visibleBuildings.map((building) {
                final floors = List<FloorPlan>.from(building.resolvedFloors)
                  ..sort((a, b) => b.levelNumber.compareTo(a.levelNumber));
                final (statusColor, statusBg) = switch (building.planStatus) {
                  PlanStatus.verified => (AppColors.modernBlue, AppColors.softBlue),
                  PlanStatus.needsReview => (AppColors.emergencyRed, AppColors.softRed),
                  PlanStatus.draft => (AppColors.mutedText, AppColors.lightGrey),
                };

                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              building.name,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.slateText,
                                  ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              building.planStatus.label,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...floors.map(
                        (floor) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              onTap: () => _openFloorPlan(building, floor),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: Container(
                                width: 42,
                                height: 42,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.softBlue,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  floor.badgeLabel,
                                  style: const TextStyle(
                                    color: AppColors.modernBlue,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              title: Text(
                                floor.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.slateText,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 2),
                                  Text(
                                    'Plan: ${floor.layoutStatusLabel}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: (floor.hasManualLayout || floor.hasUploadedPlan)
                                          ? AppColors.modernBlue
                                          : AppColors.emergencyRed,
                                    ),
                                  ),
                                  Text(
                                    '${floor.exitCount} Exits • ${floor.equipmentCount} Gear${floor.zoneSummary.isEmpty ? '' : ' • ${floor.zoneSummary}'}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 16,
                                color: AppColors.mutedText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
