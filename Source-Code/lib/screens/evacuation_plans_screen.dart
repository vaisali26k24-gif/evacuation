import 'package:material_ui/material_ui.dart';

import '../l10n/app_translations.dart';
import '../models/building_profile.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_theme.dart';
import 'floor_layout_screen.dart';
import 'history_screen.dart';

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
  final _pdfReportService = PdfReportService();
  final Set<String> _exportingBuildingIds = {};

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

  void _openPlanHistory() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const HistoryScreen()));
  }

  Future<void> _exportBuildingReport(BuildingProfile building) async {
    setState(() => _exportingBuildingIds.add(building.id));
    try {
      await _pdfReportService.exportBuildingReport(building);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('PDF report is ready to save or share.')),
        ),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${context.tr('Unable to export PDF report:')} $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportingBuildingIds.remove(building.id));
      }
    }
  }

  Future<void> _openEmergencyPlanForm(
    BuildingProfile building, {
    EmergencyEvacuationPlan? existing,
  }) async {
    if (building.evacuationRoutes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Create at least one route first.'))),
      );
      return;
    }

    final usedScenarios = building.emergencyPlans
        .where((plan) => plan.id != existing?.id)
        .map((plan) => plan.scenario)
        .toSet();
    final availableScenarios = EmergencyScenario.values
        .where(
          (scenario) =>
              scenario == existing?.scenario ||
              !usedScenarios.contains(scenario),
        )
        .toList();

    final result = await showModalBottomSheet<EmergencyEvacuationPlan>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EmergencyPlanFormSheet(
        building: building,
        availableScenarios: availableScenarios,
        existing: existing,
      ),
    );
    if (result == null || !mounted) return;

    final plans = List<EmergencyEvacuationPlan>.from(building.emergencyPlans);
    if (existing != null) {
      plans.removeWhere((plan) => plan.id == existing.id);
    }
    plans.add(result);
    widget.onUpdateBuilding(
      building.copyWith(emergencyPlans: plans, updatedAt: DateTime.now()),
    );
  }

  Future<void> _deleteEmergencyPlan(
    BuildingProfile building,
    EmergencyEvacuationPlan plan,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete emergency plan?'),
        content: Text('Remove the ${plan.scenario.label} evacuation plan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    widget.onUpdateBuilding(
      building.copyWith(
        emergencyPlans: building.emergencyPlans
            .where((item) => item.id != plan.id)
            .toList(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  Widget _buildEmergencyPlansCard(BuildingProfile building) {
    final usedScenarios = building.emergencyPlans
        .map((plan) => plan.scenario)
        .toSet();
    final canAddPlan =
        building.evacuationRoutes.isNotEmpty &&
        EmergencyScenario.values.any(
          (scenario) => !usedScenarios.contains(scenario),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    building.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.slateText,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Download PDF report',
                  onPressed: _exportingBuildingIds.contains(building.id)
                      ? null
                      : () => _exportBuildingReport(building),
                  icon: _exportingBuildingIds.contains(building.id)
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.picture_as_pdf_outlined,
                          color: AppColors.emergencyRed,
                        ),
                ),
                TextButton.icon(
                  onPressed: canAddPlan
                      ? () => _openEmergencyPlanForm(building)
                      : null,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.tr('Add Plan')),
                ),
              ],
            ),
            if (building.evacuationRoutes.isEmpty)
              Text(
                context.tr(
                  'Create a route from the Routes tab before adding an emergency plan.',
                ),
                style: TextStyle(fontSize: 12, color: AppColors.mutedText),
              )
            else if (building.emergencyPlans.isEmpty)
              Text(
                context.tr(
                  'No scenario plans yet. Add a fire, earthquake, or gas leakage plan.',
                ),
                style: TextStyle(fontSize: 12, color: AppColors.mutedText),
              ),
            ...building.emergencyPlans.map(
              (plan) => _buildEmergencyPlanCard(building, plan),
            ),
            if (building.evacuationRoutes.isNotEmpty &&
                !canAddPlan &&
                building.emergencyPlans.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  context.tr(
                    'All emergency scenario plans have been created for this building.',
                  ),
                  style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyPlanCard(
    BuildingProfile building,
    EmergencyEvacuationPlan plan,
  ) {
    final selectedRoutes = building.evacuationRoutes
        .where((route) => plan.routeIds.contains(route.id))
        .toList();
    final floorsById = {
      for (final floor in building.resolvedFloors) floor.id: floor,
    };
    final routesByFloor = <String, List<EvacuationRoutePlan>>{};
    for (final route in selectedRoutes) {
      routesByFloor.putIfAbsent(route.floorId, () => []).add(route);
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.emergency_rounded,
                color: AppColors.emergencyRed,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${context.tr(plan.scenario.label)} '
                  '${context.tr('Evacuation Plan')}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.slateText,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit emergency plan',
                onPressed: () =>
                    _openEmergencyPlanForm(building, existing: plan),
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AppColors.modernBlue,
                ),
              ),
              IconButton(
                tooltip: 'Delete emergency plan',
                onPressed: () => _deleteEmergencyPlan(building, plan),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.emergencyRed,
                ),
              ),
            ],
          ),
          if (selectedRoutes.isEmpty)
            const Text(
              'No routes are currently linked to this plan.',
              style: TextStyle(fontSize: 12, color: AppColors.mutedText),
            )
          else
            ...routesByFloor.entries.map((entry) {
              final floor = floorsById[entry.key];
              if (floor == null) {
                return const Text(
                  'A selected route references a floor that is no longer available.',
                  style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                );
              }
              final designatedExitIds = entry.value
                  .map((route) => route.exitMarkerId)
                  .toSet();
              final alternatives = floor.detectedExits
                  .where((exit) => !designatedExitIds.contains(exit.id))
                  .map((exit) => exit.label)
                  .toList();
              final assemblyPoints = floor.resolvedMarkers
                  .where(
                    (marker) => marker.category == SafetyCategory.assemblyPoint,
                  )
                  .map((marker) => marker.label)
                  .toSet()
                  .toList();

              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${floor.badgeLabel} • ${floor.name}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepBlue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...entry.value.map((route) {
                      final exitLabel =
                          route.findExitOnFloor(floor)?.label ??
                          route.exitLabel;
                      final path = route.findPathOnFloor(floor);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          'Selected route: ${route.fromLocation} → $exitLabel'
                          '${path == null ? '' : ' (${path.length - 1} steps)'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.slateText,
                          ),
                        ),
                      );
                    }),
                    Text(
                      'Alternative exits: ${alternatives.isEmpty ? 'None mapped' : alternatives.join(', ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.mutedText,
                      ),
                    ),
                    Text(
                      'Designated assembly point(s): ${assemblyPoints.isEmpty ? 'Not designated' : assemblyPoints.join(', ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...plan.scenario.instructions.map(
                      (instruction) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '• ${context.tr(instruction)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.slateText,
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _openPlanHistory,
                icon: const Icon(Icons.history_rounded),
                label: Text(context.tr('Plan History')),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'View every building floor alongside its evacuation plan, exits, and layout.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.mutedText),
            ),
            const SizedBox(height: 16),
            Card(
              color: AppColors.softRed,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.emergencyRed,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.tr(
                          'Generated evacuation guidance is not an approved safety plan. During an emergency, follow emergency personnel and official instructions.',
                        ),
                        style: const TextStyle(
                          color: AppColors.emergencyRed,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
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
                      child: const Icon(
                        Icons.layers_rounded,
                        color: AppColors.modernBlue,
                      ),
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
                      label: Text(context.tr('All Buildings')),
                      selected: _selectedBuildingId == null,
                      onSelected: (_) =>
                          setState(() => _selectedBuildingId = null),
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
            if (visibleBuildings.isNotEmpty) ...[
              Text(
                'Emergency Scenario Plans',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.slateText,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Create floor-wise response instructions for different emergencies.',
                style: TextStyle(fontSize: 12, color: AppColors.mutedText),
              ),
              const SizedBox(height: 10),
              ...visibleBuildings.map(_buildEmergencyPlansCard),
              const SizedBox(height: 18),
            ],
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
                  PlanStatus.verified => (
                    AppColors.modernBlue,
                    AppColors.softBlue,
                  ),
                  PlanStatus.needsReview => (
                    AppColors.emergencyRed,
                    AppColors.softRed,
                  ),
                  PlanStatus.draft => (
                    AppColors.mutedText,
                    AppColors.lightGrey,
                  ),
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
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.slateText,
                                  ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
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
                                      color:
                                          (floor.hasManualLayout ||
                                              floor.hasUploadedPlan)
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

class _EmergencyPlanFormSheet extends StatefulWidget {
  const _EmergencyPlanFormSheet({
    required this.building,
    required this.availableScenarios,
    this.existing,
  });

  final BuildingProfile building;
  final List<EmergencyScenario> availableScenarios;
  final EmergencyEvacuationPlan? existing;

  @override
  State<_EmergencyPlanFormSheet> createState() =>
      _EmergencyPlanFormSheetState();
}

class _EmergencyPlanFormSheetState extends State<_EmergencyPlanFormSheet> {
  late EmergencyScenario _scenario;
  late Set<String> _selectedRouteIds;
  bool _routeSelectionError = false;

  @override
  void initState() {
    super.initState();
    _scenario = widget.existing?.scenario ?? widget.availableScenarios.first;
    _selectedRouteIds = widget.existing == null
        ? {}
        : widget.existing!.routeIds.toSet();
  }

  void _save() {
    if (_selectedRouteIds.isEmpty) {
      setState(() => _routeSelectionError = true);
      return;
    }

    Navigator.of(context).pop(
      EmergencyEvacuationPlan(
        id:
            widget.existing?.id ??
            'emergency-${DateTime.now().microsecondsSinceEpoch}',
        scenario: _scenario,
        routeIds: _selectedRouteIds.toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(
                      isEdit ? 'Edit Emergency Plan' : 'Create Emergency Plan',
                    ),
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            InputDecorator(
              decoration: InputDecoration(labelText: context.tr('Building')),
              child: Text(widget.building.name),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<EmergencyScenario>(
              initialValue: _scenario,
              decoration: InputDecoration(
                labelText: context.tr('Emergency type'),
              ),
              items: widget.availableScenarios
                  .map(
                    (scenario) => DropdownMenuItem(
                      value: scenario,
                      child: Text(context.tr(scenario.label)),
                    ),
                  )
                  .toList(),
              onChanged: (scenario) {
                if (scenario != null) {
                  setState(() => _scenario = scenario);
                }
              },
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('Routes included in this plan'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.slateText,
              ),
            ),
            const SizedBox(height: 6),
            ...widget.building.evacuationRoutes.map((route) {
              final floor = widget.building.resolvedFloors
                  .where((item) => item.id == route.floorId)
                  .firstOrNull;
              final floorDescription = floor == null
                  ? 'Floor unavailable'
                  : '${floor.badgeLabel} • ${floor.name}';
              final exitLabel = floor == null
                  ? route.exitLabel
                  : route.findExitOnFloor(floor)?.label ?? route.exitLabel;
              return CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _selectedRouteIds.contains(route.id),
                title: Text(route.fromLocation),
                subtitle: Text('$floorDescription • $exitLabel'),
                onChanged: (selected) {
                  setState(() {
                    if (selected == true) {
                      _selectedRouteIds.add(route.id);
                    } else {
                      _selectedRouteIds.remove(route.id);
                    }
                    _routeSelectionError = false;
                  });
                },
              );
            }),
            if (_routeSelectionError)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  context.tr(
                    'Select at least one route for this emergency plan.',
                  ),
                  style: TextStyle(color: AppColors.emergencyRed, fontSize: 12),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: widget.building.evacuationRoutes.isEmpty
                  ? null
                  : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(
                context.tr(isEdit ? 'Save Emergency Plan' : 'Create Plan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
