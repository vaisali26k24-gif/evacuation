import 'package:material_ui/material_ui.dart';

import '../l10n/app_translations.dart';
import '../models/building_profile.dart';
import '../theme/app_theme.dart';

class EvacuationRoutesScreen extends StatefulWidget {
  const EvacuationRoutesScreen({
    super.key,
    required this.buildings,
    required this.onUpdateBuilding,
  });

  final List<BuildingProfile> buildings;
  final ValueChanged<BuildingProfile> onUpdateBuilding;

  @override
  State<EvacuationRoutesScreen> createState() => _EvacuationRoutesScreenState();
}

class _EvacuationRoutesScreenState extends State<EvacuationRoutesScreen> {
  String? _selectedBuildingId;

  Future<void> _openRouteForm({
    required BuildingProfile building,
    EvacuationRoutePlan? existing,
  }) async {
    final result = await showModalBottomSheet<_EvacuationRouteFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EvacuationRouteFormSheet(
        buildings: widget.buildings,
        initialBuildingId: building.id,
        existing: existing,
      ),
    );

    if (result == null || !mounted) return;
    final selectedBuilding = widget.buildings.firstWhere(
      (item) => item.id == result.buildingId,
      orElse: () => building,
    );
    final routes = List<EvacuationRoutePlan>.from(
      selectedBuilding.evacuationRoutes,
    );
    if (existing != null) {
      routes.removeWhere((route) => route.id == existing.id);
    }
    routes.add(result.route);

    widget.onUpdateBuilding(
      selectedBuilding.copyWith(
        evacuationRoutes: routes,
        routeCount: existing == null
            ? selectedBuilding.routeCount + 1
            : selectedBuilding.routeCount,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> _deleteRoute(
    BuildingProfile building,
    EvacuationRoutePlan route,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete evacuation route?'),
        content: Text('Remove the route from ${route.fromLocation}?'),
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

    final routes = building.evacuationRoutes
        .where((item) => item.id != route.id)
        .toList();
    widget.onUpdateBuilding(
      building.copyWith(
        evacuationRoutes: routes,
        emergencyPlans: building.emergencyPlans
            .map(
              (plan) => plan.copyWith(
                routeIds: plan.routeIds
                    .where((routeId) => routeId != route.id)
                    .toList(),
              ),
            )
            .toList(),
        routeCount: (building.routeCount - 1).clamp(0, building.routeCount),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleBuildings = _selectedBuildingId == null
        ? widget.buildings
        : widget.buildings
              .where((building) => building.id == _selectedBuildingId)
              .toList();
    final savedRouteCount = visibleBuildings.fold<int>(
      0,
      (total, building) => total + building.evacuationRoutes.length,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: widget.buildings.isEmpty
          ? null
          : FloatingActionButton.extended(
              heroTag: 'evacuation-routes-create',
              onPressed: () => _openRouteForm(building: widget.buildings.first),
              backgroundColor: AppColors.modernBlue,
              foregroundColor: AppColors.pureWhite,
              icon: const Icon(Icons.add_road_rounded),
              label: Text(context.tr('Create Route')),
            ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
          children: [
            Text(
              context.tr('Evacuation Routes'),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.slateText,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr(
                'Connect rooms and other locations to an emergency exit on each floor.',
              ),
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
                          'Route suggestions are not approved safety plans. During an emergency, follow emergency personnel and official instructions.',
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
                        Icons.alt_route_rounded,
                        color: AppColors.modernBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$savedRouteCount routes created • '
                        '${visibleBuildings.length} buildings',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.slateText,
                        ),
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
                      (building) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(building.name),
                          selected: _selectedBuildingId == building.id,
                          onSelected: (_) => setState(
                            () => _selectedBuildingId =
                                _selectedBuildingId == building.id
                                ? null
                                : building.id,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            if (visibleBuildings.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    context.tr(
                      'No buildings available. Add a building before creating evacuation routes.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                ),
              )
            else
              ...visibleBuildings.map((building) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        building.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.slateText,
                            ),
                      ),
                      const SizedBox(height: 8),
                      if (building.evacuationRoutes.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              'No routes created for ${building.name} yet.',
                              style: const TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        )
                      else
                        ...building.evacuationRoutes.map((route) {
                          final floor = building.resolvedFloors
                              .where((item) => item.id == route.floorId)
                              .firstOrNull;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: Column(
                                children: [
                                  ListTile(
                                    leading: Container(
                                      padding: const EdgeInsets.all(9),
                                      decoration: BoxDecoration(
                                        color: AppColors.softBlue,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.alt_route_rounded,
                                        color: AppColors.modernBlue,
                                      ),
                                    ),
                                    title: Text(
                                      route.fromLocation,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.slateText,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${floor?.badgeLabel ?? 'Floor'} • '
                                      '${floor?.name ?? 'Floor unavailable'}\n'
                                      'Emergency exit: ${_currentExitLabel(building, route)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.mutedText,
                                      ),
                                    ),
                                    isThreeLine: true,
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Edit route',
                                          onPressed: () => _openRouteForm(
                                            building: building,
                                            existing: route,
                                          ),
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            color: AppColors.modernBlue,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete route',
                                          onPressed: () =>
                                              _deleteRoute(building, route),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: AppColors.emergencyRed,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (floor != null)
                                    _EvacuationRouteMap(
                                      floor: floor,
                                      route: route,
                                    ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  String _currentExitLabel(
    BuildingProfile building,
    EvacuationRoutePlan route,
  ) {
    for (final floor in building.resolvedFloors) {
      if (floor.id != route.floorId) continue;
      for (final exit in floor.verifiedExits) {
        if (exit.id == route.exitMarkerId) return exit.label;
      }
    }
    return route.exitLabel;
  }
}

class _EvacuationRouteMap extends StatelessWidget {
  const _EvacuationRouteMap({required this.floor, required this.route});

  final FloorPlan floor;
  final EvacuationRoutePlan route;

  @override
  Widget build(BuildContext context) {
    final cols = floor.layoutCols > 0 ? floor.layoutCols : 8;
    final rows = floor.layoutRows > 0 ? floor.layoutRows : 6;
    final cells = _routeLayoutCells(floor);
    final exits = floor.detectedExits;
    final designatedExit = exits
        .where((exit) => exit.id == route.exitMarkerId)
        .firstOrNull;
    final path = route.findPathOnFloor(floor);
    final alternatives =
        floor.verifiedExits
            .where((exit) => exit.id != route.exitMarkerId)
            .map((exit) {
              final alternateRoute = EvacuationRoutePlan(
                id: 'alternative',
                floorId: floor.id,
                fromLocation: route.fromLocation,
                exitMarkerId: exit.id,
                exitLabel: exit.label,
                startRow: route.startRow,
                startCol: route.startCol,
                accessible: route.accessible,
              );
              return (exit: exit, path: alternateRoute.findPathOnFloor(floor));
            })
            .where((alternative) => alternative.path != null)
            .toList()
          ..sort((a, b) => a.path!.length.compareTo(b.path!.length));
    final alternative = alternatives.firstOrNull;
    final alternativePath = alternative?.path;
    final startIndex = route.startRow == null || route.startCol == null
        ? null
        : (route.startRow! - 1) * cols + route.startCol! - 1;
    final unmappedExits = exits
        .where(
          (exit) =>
              exit.row == null ||
              exit.col == null ||
              exit.row! < 1 ||
              exit.row! > rows ||
              exit.col! < 1 ||
              exit.col! > cols,
        )
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detailed evacuation map • ${floor.name}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.slateText,
            ),
          ),
          const SizedBox(height: 10),
          AspectRatio(
            aspectRatio: cols / rows,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 3,
                mainAxisSpacing: 3,
              ),
              itemCount: rows * cols,
              itemBuilder: (context, index) {
                final exitAtCell = exits.where(
                  (exit) =>
                      exit.row == index ~/ cols + 1 &&
                      exit.col == index % cols + 1,
                );
                final designatedAtCell = exitAtCell.any(
                  (exit) => exit.id == route.exitMarkerId,
                );
                final alternativeAtCell = exitAtCell.any(
                  (exit) => exit.id == alternative?.exit.id,
                );
                final unverifiedAtCell = exitAtCell.any(
                  (exit) => !exit.isVerified,
                );
                final isStart = index == startIndex;
                final pathPosition = path?.indexOf(index) ?? -1;
                final alternativePosition =
                    alternativePath?.indexOf(index) ?? -1;

                Widget child;
                Color background;
                Color border;
                if (designatedAtCell) {
                  child = const Icon(
                    Icons.exit_to_app_rounded,
                    color: AppColors.pureWhite,
                    size: 18,
                  );
                  background = AppColors.emergencyRed;
                  border = AppColors.emergencyRed;
                } else if (alternativeAtCell) {
                  child = Icon(
                    Icons.exit_to_app_rounded,
                    color: Colors.orange.shade800,
                    size: 18,
                  );
                  background = Colors.orange.withValues(alpha: 0.15);
                  border = Colors.orange.shade700;
                } else if (unverifiedAtCell) {
                  child = Icon(
                    Icons.help_outline_rounded,
                    color: Colors.orange.shade800,
                    size: 18,
                  );
                  background = Colors.orange.withValues(alpha: 0.08);
                  border = Colors.orange.shade700;
                } else if (isStart) {
                  child = const Icon(
                    Icons.trip_origin_rounded,
                    color: Colors.green,
                    size: 18,
                  );
                  background = Colors.green.withValues(alpha: 0.14);
                  border = Colors.green;
                } else if (pathPosition >= 0 &&
                    path != null &&
                    pathPosition < path.length - 1) {
                  child = Icon(
                    _directionIcon(index, path[pathPosition + 1], cols),
                    color: AppColors.modernBlue,
                    size: 18,
                  );
                  background = AppColors.softBlue;
                  border = AppColors.modernBlue;
                } else if (alternativePosition >= 0 &&
                    alternativePath != null &&
                    alternativePosition < alternativePath.length - 1) {
                  child = Icon(
                    _directionIcon(
                      index,
                      alternativePath[alternativePosition + 1],
                      cols,
                    ),
                    color: Colors.orange.shade800,
                    size: 18,
                  );
                  background = Colors.orange.withValues(alpha: 0.12);
                  border = Colors.orange.shade700;
                } else {
                  final cell = cells[index];
                  child = cell == LayoutCellType.empty
                      ? const SizedBox.shrink()
                      : Icon(
                          _routeLayoutCellIcon(cell),
                          color: _routeLayoutCellColor(cell),
                          size: 15,
                        );
                  background = cell == LayoutCellType.empty
                      ? AppColors.pureWhite
                      : _routeLayoutCellColor(cell).withValues(alpha: 0.15);
                  border = cell == LayoutCellType.empty
                      ? AppColors.borderGrey
                      : _routeLayoutCellColor(cell);
                }

                return Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: background,
                    border: Border.all(color: border),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: child,
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _RouteMapLegend(
                icon: Icons.trip_origin_rounded,
                color: Colors.green,
                label: 'Starting room',
              ),
              _RouteMapLegend(
                icon: Icons.arrow_forward_rounded,
                color: AppColors.modernBlue,
                label: 'Designated route',
              ),
              _RouteMapLegend(
                icon: Icons.exit_to_app_rounded,
                color: AppColors.emergencyRed,
                label: 'Designated exit',
              ),
              _RouteMapLegend(
                icon: Icons.help_outline_rounded,
                color: Colors.orange,
                label: 'Unverified exit (not routed)',
              ),
              if (alternative != null) ...[
                const _RouteMapLegend(
                  icon: Icons.arrow_forward_rounded,
                  color: Colors.orange,
                  label: 'Alternative route',
                ),
                const _RouteMapLegend(
                  icon: Icons.exit_to_app_rounded,
                  color: Colors.orange,
                  label: 'Alternative exit',
                ),
              ],
              _RouteMapLegend(
                icon: Icons.meeting_room_outlined,
                color: AppColors.deepBlue,
                label: 'Room',
              ),
              _RouteMapLegend(
                icon: Icons.linear_scale_rounded,
                color: AppColors.modernBlue,
                label: 'Corridor',
              ),
              _RouteMapLegend(
                icon: Icons.stairs_outlined,
                color: AppColors.deepBlue,
                label: 'Staircase',
              ),
              _RouteMapLegend(
                icon: Icons.groups_outlined,
                color: AppColors.modernBlue,
                label: 'Assembly point',
              ),
            ],
          ),
          if (path == null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                route.startRow == null || route.startCol == null
                    ? 'Edit this route and select its starting point to show directional arrows.'
                    : designatedExit == null || !designatedExit.isVerified
                    ? 'Verify the designated exit in Exits & Gear before using this route.'
                    : designatedExit.row == null || designatedExit.col == null
                    ? 'Place the designated exit on this floor plan to show directional arrows.'
                    : 'No clear path was found. Check the floor layout for blocked cells.',
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                ),
              ),
            ),
          if (unmappedExits.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Unmapped exits: ${unmappedExits.map((exit) => exit.label).join(', ')}. '
                'Place them on the floor plan to highlight them here.',
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _directionIcon(int current, int next, int cols) {
    if (next == current - cols) return Icons.arrow_upward_rounded;
    if (next == current + cols) return Icons.arrow_downward_rounded;
    if (next == current - 1) return Icons.arrow_back_rounded;
    return Icons.arrow_forward_rounded;
  }
}

class _RouteMapLegend extends StatelessWidget {
  const _RouteMapLegend({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
        ),
      ],
    );
  }
}

List<LayoutCellType> _routeLayoutCells(FloorPlan floor) {
  final cols = floor.layoutCols > 0 ? floor.layoutCols : 8;
  final rows = floor.layoutRows > 0 ? floor.layoutRows : 6;
  final total = cols * rows;
  return floor.layoutCells.length == total
      ? floor.layoutCells
      : List<LayoutCellType>.filled(total, LayoutCellType.empty);
}

Color _routeLayoutCellColor(LayoutCellType cell) => switch (cell) {
  LayoutCellType.empty => AppColors.mutedText,
  LayoutCellType.wall => AppColors.slateText,
  LayoutCellType.blocked => AppColors.slateText,
  LayoutCellType.locked => AppColors.emergencyRed,
  LayoutCellType.hazard => AppColors.emergencyRed,
  LayoutCellType.room => AppColors.deepBlue,
  LayoutCellType.corridor => AppColors.modernBlue,
  LayoutCellType.exit => AppColors.emergencyRed,
  LayoutCellType.stairs => AppColors.deepBlue,
  LayoutCellType.extinguisher => AppColors.emergencyRed,
  LayoutCellType.firstAid => AppColors.modernBlue,
  LayoutCellType.fireAlarm => AppColors.emergencyRed,
  LayoutCellType.assemblyPoint => AppColors.modernBlue,
};

IconData _routeLayoutCellIcon(LayoutCellType cell) => switch (cell) {
  LayoutCellType.empty => Icons.circle_outlined,
  LayoutCellType.wall => Icons.crop_square_rounded,
  LayoutCellType.blocked => Icons.block_rounded,
  LayoutCellType.locked => Icons.lock_outline_rounded,
  LayoutCellType.hazard => Icons.warning_amber_rounded,
  LayoutCellType.room => Icons.meeting_room_outlined,
  LayoutCellType.corridor => Icons.linear_scale_rounded,
  LayoutCellType.exit => Icons.exit_to_app_rounded,
  LayoutCellType.stairs => Icons.stairs_outlined,
  LayoutCellType.extinguisher => Icons.fire_extinguisher_rounded,
  LayoutCellType.firstAid => Icons.medical_services_outlined,
  LayoutCellType.fireAlarm => Icons.campaign_outlined,
  LayoutCellType.assemblyPoint => Icons.groups_outlined,
};

class _EvacuationRouteFormSheet extends StatefulWidget {
  const _EvacuationRouteFormSheet({
    required this.buildings,
    required this.initialBuildingId,
    this.existing,
  });

  final List<BuildingProfile> buildings;
  final String initialBuildingId;
  final EvacuationRoutePlan? existing;

  @override
  State<_EvacuationRouteFormSheet> createState() =>
      _EvacuationRouteFormSheetState();
}

class _EvacuationRouteFormSheetState extends State<_EvacuationRouteFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _locationController;
  late String _buildingId;
  late String _floorId;
  String? _exitMarkerId;
  int? _startRow;
  int? _startCol;
  bool _startPointError = false;
  bool _accessibleOnly = false;

  BuildingProfile get _building => widget.buildings.firstWhere(
    (item) => item.id == _buildingId,
    orElse: () => widget.buildings.first,
  );

  List<FloorPlan> get _floors => _building.resolvedFloors;

  FloorPlan get _floor => _floors.firstWhere(
    (item) => item.id == _floorId,
    orElse: () => _floors.first,
  );

  List<SafetyMarker> get _exits => _floor.verifiedExits;

  List<_ExitSuggestion> get _exitSuggestions {
    if (_startRow == null || _startCol == null) return const [];
    final suggestions = <_ExitSuggestion>[];
    for (final exit in _exits) {
      final candidate = EvacuationRoutePlan(
        id: 'suggestion',
        floorId: _floor.id,
        fromLocation: _locationController.text.trim(),
        exitMarkerId: exit.id,
        exitLabel: exit.label,
        startRow: _startRow,
        startCol: _startCol,
        accessible: _accessibleOnly,
      );
      final path = candidate.findPathOnFloor(_floor);
      if (path != null) {
        suggestions.add(_ExitSuggestion(exit: exit, steps: path.length - 1));
      }
    }
    suggestions.sort((a, b) => a.steps.compareTo(b.steps));
    return suggestions;
  }

  @override
  void initState() {
    super.initState();
    _buildingId = widget.initialBuildingId;
    final selectedBuilding = widget.buildings.firstWhere(
      (item) => item.id == _buildingId,
      orElse: () => widget.buildings.first,
    );
    final selectedFloor = selectedBuilding.resolvedFloors.firstWhere(
      (floor) => floor.id == widget.existing?.floorId,
      orElse: () => selectedBuilding.resolvedFloors.first,
    );
    _floorId = selectedFloor.id;
    final exits = selectedFloor.verifiedExits;
    _exitMarkerId =
        exits.any((exit) => exit.id == widget.existing?.exitMarkerId)
        ? widget.existing!.exitMarkerId
        : exits.firstOrNull?.id;
    _startRow = widget.existing?.startRow;
    _startCol = widget.existing?.startCol;
    _accessibleOnly = widget.existing?.accessible ?? false;
    _locationController = TextEditingController(
      text: widget.existing?.fromLocation ?? '',
    );
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_startRow == null || _startCol == null) {
      setState(() => _startPointError = true);
      return;
    }
    final exit = _exits
        .where((marker) => marker.id == _exitMarkerId)
        .firstOrNull;
    if (exit == null) return;
    final route = EvacuationRoutePlan(
      id:
          widget.existing?.id ??
          'route-${DateTime.now().microsecondsSinceEpoch}',
      floorId: _floor.id,
      fromLocation: _locationController.text.trim(),
      exitMarkerId: exit.id,
      exitLabel: exit.label,
      startRow: _startRow,
      startCol: _startCol,
      accessible: _accessibleOnly,
    );
    if (route.findPathOnFloor(_floor) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No safe path to this verified exit exists on the current floor layout.',
          ),
        ),
      );
      return;
    }
    Navigator.of(
      context,
    ).pop(_EvacuationRouteFormResult(buildingId: _building.id, route: route));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final exits = _exits;
    final selectedExitId = exits.any((exit) => exit.id == _exitMarkerId)
        ? _exitMarkerId
        : exits.firstOrNull?.id;
    final cols = _floor.layoutCols > 0 ? _floor.layoutCols : 8;
    final rows = _floor.layoutRows > 0 ? _floor.layoutRows : 6;
    final cells = _routeLayoutCells(_floor);
    final exitSuggestions = _exitSuggestions;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit
                          ? context.tr('Edit Evacuation Route')
                          : context.tr('Create Evacuation Route'),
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
              if (isEdit)
                InputDecorator(
                  decoration: InputDecoration(
                    labelText: context.tr('Building'),
                  ),
                  child: Text(_building.name),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _buildingId,
                  decoration: InputDecoration(
                    labelText: context.tr('Building'),
                  ),
                  items: widget.buildings
                      .map(
                        (building) => DropdownMenuItem(
                          value: building.id,
                          child: Text(building.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    final building = widget.buildings.firstWhere(
                      (item) => item.id == value,
                    );
                    setState(() {
                      _buildingId = value;
                      _floorId = building.resolvedFloors.first.id;
                      _exitMarkerId = building
                          .resolvedFloors
                          .first
                          .verifiedExits
                          .firstOrNull
                          ?.id;
                      _startRow = null;
                      _startCol = null;
                      _startPointError = false;
                    });
                  },
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('floor-$_buildingId'),
                initialValue: _floor.id,
                decoration: InputDecoration(labelText: context.tr('Floor')),
                items: _floors
                    .map(
                      (floor) => DropdownMenuItem(
                        value: floor.id,
                        child: Text('${floor.badgeLabel} • ${floor.name}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  final floor = _floors.firstWhere((item) => item.id == value);
                  setState(() {
                    _floorId = value;
                    _exitMarkerId = floor.verifiedExits.firstOrNull?.id;
                    _startRow = null;
                    _startCol = null;
                    _startPointError = false;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                decoration: InputDecoration(
                  labelText: context.tr('Starting room or location'),
                  hintText: 'e.g. Room 203, West Lab, or Main Lobby',
                  prefixIcon: const Icon(Icons.room_outlined),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? context.tr('Enter a starting room or location')
                    : null,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _accessibleOnly,
                title: const Text('Step-free route'),
                subtitle: const Text(
                  'Avoid stairs. Confirm ramps, doors and clearances on site; '
                  'this map alone cannot certify accessibility.',
                ),
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _accessibleOnly = value);
                },
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('Tap the starting point on the floor map'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.slateText,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Automatic routes are suggestions, not approved safety plans. '
                'Have authorized safety personnel review them.',
                style: TextStyle(
                  color: AppColors.emergencyRed,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              AspectRatio(
                aspectRatio: cols / rows,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: rows * cols,
                  itemBuilder: (context, index) {
                    final row = index ~/ cols + 1;
                    final col = index % cols + 1;
                    final cell = cells[index];
                    final isSelected = row == _startRow && col == _startCol;
                    final isBlocked =
                        !cell.isPassable(accessibleOnly: _accessibleOnly) ||
                        cell == LayoutCellType.exit ||
                        _exits.any(
                          (exit) => exit.row == row && exit.col == col,
                        );
                    return InkWell(
                      key: ValueKey('route-origin-$row-$col'),
                      onTap: isBlocked
                          ? null
                          : () => setState(() {
                              _startRow = row;
                              _startCol = col;
                              _startPointError = false;
                              final suggestions = _exitSuggestions;
                              if (suggestions.isNotEmpty) {
                                _exitMarkerId = suggestions.first.exit.id;
                              }
                            }),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.softBlue
                              : isBlocked
                              ? AppColors.slateText.withValues(alpha: 0.12)
                              : cell == LayoutCellType.room
                              ? AppColors.softBlue
                              : AppColors.pureWhite,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.modernBlue
                                : isBlocked
                                ? AppColors.slateText
                                : AppColors.borderGrey,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.trip_origin_rounded,
                                color: AppColors.modernBlue,
                                size: 18,
                              )
                            : cell == LayoutCellType.empty
                            ? null
                            : Icon(
                                _routeLayoutCellIcon(cell),
                                color: _routeLayoutCellColor(cell),
                                size: 15,
                              ),
                      ),
                    );
                  },
                ),
              ),
              if (_startPointError)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    context.tr('Select a starting point on the floor map'),
                    style: TextStyle(
                      color: AppColors.emergencyRed,
                      fontSize: 12,
                    ),
                  ),
                ),
              if (_startRow != null && _startCol != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Starting point selected • Row $_startRow, Column $_startCol',
                    style: const TextStyle(
                      color: AppColors.modernBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (_startRow != null && _startCol != null) ...[
                const SizedBox(height: 10),
                Text(
                  context.tr('Automatic exit suggestions'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.slateText,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                if (exitSuggestions.isEmpty)
                  Text(
                    context.tr(
                      'No reachable verified exits. Map and verify an exit, then confirm a clear path.',
                    ),
                    style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                  )
                else ...[
                  Text(
                    'Recommended exit: ${exitSuggestions.first.exit.label} '
                    '• ${exitSuggestions.first.steps} steps',
                    style: const TextStyle(
                      color: AppColors.modernBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: exitSuggestions.map((suggestion) {
                      return ChoiceChip(
                        label: Text(
                          '${suggestion.exit.label} • ${suggestion.steps} steps',
                        ),
                        selected: suggestion.exit.id == _exitMarkerId,
                        onSelected: (_) =>
                            setState(() => _exitMarkerId = suggestion.exit.id),
                      );
                    }).toList(),
                  ),
                ],
              ],
              const SizedBox(height: 12),
              if (exits.isEmpty)
                Text(
                  context.tr(
                    'No verified emergency exits are available on this floor. Map and verify an exit in Exits & Gear before creating a route.',
                  ),
                  style: TextStyle(color: AppColors.emergencyRed, fontSize: 12),
                )
              else
                DropdownButtonFormField<String>(
                  key: ValueKey('exit-$_floorId'),
                  initialValue: selectedExitId,
                  decoration: InputDecoration(
                    labelText: context.tr('Emergency exit'),
                    prefixIcon: const Icon(Icons.exit_to_app_rounded),
                  ),
                  items: exits
                      .map(
                        (exit) => DropdownMenuItem(
                          value: exit.id,
                          child: Text(exit.label),
                        ),
                      )
                      .toList(),
                  validator: (value) => value == null
                      ? context.tr('Select an emergency exit')
                      : null,
                  onChanged: (value) => setState(() => _exitMarkerId = value),
                ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: exits.isEmpty ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(context.tr(isEdit ? 'Save Route' : 'Create Route')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EvacuationRouteFormResult {
  const _EvacuationRouteFormResult({
    required this.buildingId,
    required this.route,
  });

  final String buildingId;
  final EvacuationRoutePlan route;
}

class _ExitSuggestion {
  const _ExitSuggestion({required this.exit, required this.steps});

  final SafetyMarker exit;
  final int steps;
}
