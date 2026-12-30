import 'package:material_ui/material_ui.dart';

import '../l10n/app_translations.dart';
import '../models/building_profile.dart';
import '../services/evacuation_analysis_service.dart';
import '../theme/app_theme.dart';
import 'building_floors_screen.dart';
import 'building_form_sheet.dart';
import 'exit_management_screen.dart';
import 'floor_layout_screen.dart';

class BuildingDetailsScreen extends StatefulWidget {
  const BuildingDetailsScreen({
    super.key,
    required this.building,
    required this.onUpdateBuilding,
    required this.onDeleteBuilding,
  });

  final BuildingProfile building;
  final ValueChanged<BuildingProfile> onUpdateBuilding;
  final ValueChanged<String> onDeleteBuilding;

  @override
  State<BuildingDetailsScreen> createState() => _BuildingDetailsScreenState();
}

class _BuildingDetailsScreenState extends State<BuildingDetailsScreen> {
  late BuildingProfile _building;

  @override
  void initState() {
    super.initState();
    _building = widget.building;
  }

  Future<void> _editBuilding() async {
    final updated = await BuildingFormSheet.show(context, existing: _building);
    if (updated != null && mounted) {
      setState(() => _building = updated);
      widget.onUpdateBuilding(updated);
    }
  }

  Future<void> _openExitsManager() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExitManagementScreen(
          building: _building,
          onUpdateBuilding: (updated) {
            if (mounted) {
              setState(() => _building = updated);
            }
            widget.onUpdateBuilding(updated);
          },
        ),
      ),
    );
  }

  Future<void> _openFloors() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuildingFloorsScreen(
          building: _building,
          onUpdateBuilding: (updated) {
            if (mounted) {
              setState(() => _building = updated);
            }
            widget.onUpdateBuilding(updated);
          },
        ),
      ),
    );
  }

  Future<void> _openFloorLayout(FloorPlan floor) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FloorLayoutScreen(
          buildingName: _building.name,
          floor: floor,
          onSaveFloor: (savedFloor) {
            final updatedFloors = _building.resolvedFloors
                .map((f) => f.id == savedFloor.id ? savedFloor : f)
                .toList();
            final updated = _building.copyWith(
              floorPlans: updatedFloors,
              updatedAt: DateTime.now(),
            );
            if (mounted) {
              setState(() => _building = updated);
            }
            widget.onUpdateBuilding(updated);
          },
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Building Profile?'),
        content: Text('Remove "${_building.name}" and its floor plans?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.emergencyRed,
              minimumSize: const Size(0, 40),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      widget.onDeleteBuilding(_building.id);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final floors = List<FloorPlan>.from(_building.resolvedFloors)
      ..sort((a, b) => b.levelNumber.compareTo(a.levelNumber));
    final analysisIssues = const EvacuationAnalysisService().analyze(_building);

    final (statusColor, statusBg) = switch (_building.planStatus) {
      PlanStatus.verified => (AppColors.modernBlue, AppColors.softBlue),
      PlanStatus.needsReview => (AppColors.emergencyRed, AppColors.softRed),
      PlanStatus.draft => (AppColors.mutedText, AppColors.lightGrey),
    };

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Building Details'),
        actions: [
          IconButton(
            tooltip: 'Edit building',
            onPressed: _editBuilding,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete building',
            onPressed: _confirmDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.emergencyRed,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.softBlue,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          color: AppColors.modernBlue,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _building.name,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.slateText,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _building.address,
                              style: const TextStyle(
                                color: AppColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _TagChip(
                        label: context.tr(_building.type),
                        color: AppColors.modernBlue,
                        background: AppColors.softBlue,
                      ),
                      _TagChip(
                        label: context.tr(
                          'Plan: ${_building.planStatus.label}',
                        ),
                        color: statusColor,
                        background: statusBg,
                      ),
                      _TagChip(
                        label: 'Max ${_building.maxOccupancy} Occupants',
                        color: AppColors.slateText,
                        background: AppColors.lightGrey,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('Emergency Safety Details'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.slateText,
                ),
              ),
              TextButton.icon(
                onPressed: _openExitsManager,
                icon: const Icon(
                  Icons.exit_to_app_rounded,
                  size: 18,
                  color: AppColors.emergencyRed,
                ),
                label: const Text('Exits & Gear'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SafetyStatCard(
                  icon: Icons.exit_to_app_rounded,
                  label: context.tr('Emergency Exits'),
                  value: '${_building.exitCount}',
                  accent: AppColors.emergencyRed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SafetyStatCard(
                  icon: Icons.alt_route_rounded,
                  label: context.tr('Evacuation Routes'),
                  value: '${_building.routeCount}',
                  accent: AppColors.modernBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SafetyStatCard(
                  icon: Icons.fire_extinguisher_rounded,
                  label: context.tr('Safety Equipment'),
                  value: '${_building.equipmentCount}',
                  accent: AppColors.emergencyRed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SafetyStatCard(
                  icon: Icons.layers_outlined,
                  label: context.tr('Total Floors'),
                  value: '${floors.length}',
                  accent: AppColors.modernBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.insights_rounded,
                        color: AppColors.modernBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.tr('Smart Evacuation Analysis'),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.slateText,
                          ),
                        ),
                      ),
                      Text(
                        '${analysisIssues.length} '
                        '${context.tr('findings')}',
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'Automated checks use the saved floor maps and routes. '
                      'Have a qualified safety professional verify every plan.',
                    ),
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  if (analysisIssues.isEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      context.tr(
                        'No common layout or planning gaps were detected.',
                      ),
                      style: TextStyle(
                        color: AppColors.modernBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    ...analysisIssues.map((issue) {
                      final isCritical =
                          issue.severity == EvacuationIssueSeverity.critical;
                      final color = isCritical
                          ? AppColors.emergencyRed
                          : AppColors.mutedText;
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              isCritical
                                  ? Icons.error_outline_rounded
                                  : Icons.warning_amber_rounded,
                              color: color,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    issue.floorName == null
                                        ? context.tr(issue.title)
                                        : '${issue.floorName}: '
                                              '${context.tr(issue.title)}',
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    context.tr(issue.details),
                                    style: const TextStyle(
                                      color: AppColors.mutedText,
                                      fontSize: 12,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.health_and_safety_outlined,
                        color: AppColors.emergencyRed,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.tr('Safety Protocols & Assembly Notes'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.slateText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _building.notes.isEmpty
                        ? context.tr(
                            'No custom emergency notes recorded. Ensure primary exits, fire extinguishers, and muster assembly points are verified.',
                          )
                        : _building.notes,
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ReadinessRow(
                    label: context.tr('Primary & Secondary Exits Marked'),
                    active: true,
                  ),
                  const SizedBox(height: 6),
                  _ReadinessRow(
                    label: context.tr(
                      'Fire Extinguishers & Safety Gear Assigned',
                    ),
                    active: _building.equipmentCount > 0,
                  ),
                  const SizedBox(height: 6),
                  _ReadinessRow(
                    label: context.tr('Evacuation Plan Verified'),
                    active: _building.planStatus == PlanStatus.verified,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${context.tr('Floor Information')} (${floors.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.slateText,
                ),
              ),
              TextButton.icon(
                onPressed: _openFloors,
                icon: const Icon(Icons.layers_outlined, size: 18),
                label: Text(context.tr('Manage Floors')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...floors.map(
            (floor) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  onTap: () => _openFloorLayout(floor),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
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
                  subtitle: Text(
                    '${floor.zoneSummary.isEmpty ? 'General floor area' : floor.zoneSummary} • ${floor.layoutStatusLabel}',
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.mutedText,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SafetyStatCard extends StatelessWidget {
  const _SafetyStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.slateText,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadinessRow extends StatelessWidget {
  const _ReadinessRow({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          active ? Icons.check_circle_rounded : Icons.pending_outlined,
          size: 18,
          color: active ? AppColors.modernBlue : AppColors.emergencyRed,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: AppColors.slateText,
            ),
          ),
        ),
      ],
    );
  }
}
