import 'package:material_ui/material_ui.dart';

import '../models/building_profile.dart';
import '../theme/app_theme.dart';

class ExitManagementScreen extends StatefulWidget {
  const ExitManagementScreen({
    super.key,
    required this.building,
    required this.onUpdateBuilding,
  });

  final BuildingProfile building;
  final ValueChanged<BuildingProfile> onUpdateBuilding;

  @override
  State<ExitManagementScreen> createState() => _ExitManagementScreenState();
}

class _ExitManagementScreenState extends State<ExitManagementScreen> {
  late BuildingProfile _building;
  SafetyCategory? _categoryFilter;

  @override
  void initState() {
    super.initState();
    _building = widget.building;
  }

  void _saveUpdatedFloors(List<FloorPlan> updatedFloors) {
    final totalExits = updatedFloors.fold<int>(
      0,
      (sum, f) => sum + f.detectedExits.length,
    );
    final totalGear = updatedFloors.fold<int>(
      0,
      (sum, f) =>
          sum +
          f.resolvedMarkers
              .where((m) => m.category != SafetyCategory.exit)
              .length,
    );
    final updated = _building.copyWith(
      floorPlans: updatedFloors,
      exitCount: totalExits,
      equipmentCount: totalGear,
      updatedAt: DateTime.now(),
    );
    setState(() => _building = updated);
    widget.onUpdateBuilding(updated);
  }

  Future<void> _openMarkerForm({
    FloorPlan? initialFloor,
    SafetyMarker? existingMarker,
  }) async {
    final floors = List<FloorPlan>.from(_building.resolvedFloors)
      ..sort((a, b) => b.levelNumber.compareTo(a.levelNumber));
    if (floors.isEmpty) return;

    final result = await showModalBottomSheet<_MarkerFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SafetyMarkerFormSheet(
        floors: floors,
        initialFloorId: initialFloor?.id ?? floors.first.id,
        existing: existingMarker,
      ),
    );

    if (result == null) return;

    final updatedFloors = floors.map((floor) {
      final currentMarkers = List<SafetyMarker>.from(floor.resolvedMarkers);
      if (existingMarker != null) {
        currentMarkers.removeWhere((m) => m.id == existingMarker.id);
      }
      if (floor.id == result.floorId) {
        currentMarkers.add(result.marker);
      }
      final floorExits = currentMarkers
          .where((m) => m.category == SafetyCategory.exit)
          .length;
      final floorGear = currentMarkers
          .where((m) => m.category != SafetyCategory.exit)
          .length;
      return floor.copyWith(
        markers: currentMarkers,
        exitCount: floorExits,
        equipmentCount: floorGear,
      );
    }).toList();

    _saveUpdatedFloors(updatedFloors);
  }

  void _deleteMarker(FloorPlan floor, SafetyMarker marker) {
    final updatedMarkers = floor.resolvedMarkers
        .where((m) => m.id != marker.id)
        .toList();
    final updatedFloors = _building.resolvedFloors.map((f) {
      if (f.id != floor.id) return f;
      return f.copyWith(
        markers: updatedMarkers,
        exitCount: updatedMarkers
            .where((m) => m.category == SafetyCategory.exit)
            .length,
        equipmentCount: updatedMarkers
            .where((m) => m.category != SafetyCategory.exit)
            .length,
      );
    }).toList();
    _saveUpdatedFloors(updatedFloors);
  }

  bool _isMappedExit(FloorPlan floor, SafetyMarker marker) {
    final row = marker.row;
    final col = marker.col;
    if (row == null ||
        col == null ||
        row < 1 ||
        col < 1 ||
        row > floor.layoutRows ||
        col > floor.layoutCols ||
        floor.layoutCells.length != floor.layoutRows * floor.layoutCols) {
      return false;
    }
    return floor.layoutCells[(row - 1) * floor.layoutCols + col - 1] ==
        LayoutCellType.exit;
  }

  void _toggleExitVerification(FloorPlan floor, SafetyMarker marker) {
    if (!marker.isVerified && !_isMappedExit(floor, marker)) return;
    final updatedFloors = _building.resolvedFloors.map((item) {
      if (item.id != floor.id) return item;
      return item.copyWith(
        markers: item.markers
            .map(
              (existing) => existing.id == marker.id
                  ? existing.copyWith(isVerified: !marker.isVerified)
                  : existing,
            )
            .toList(),
      );
    }).toList();
    _saveUpdatedFloors(updatedFloors);
  }

  @override
  Widget build(BuildContext context) {
    final floors = List<FloorPlan>.from(_building.resolvedFloors)
      ..sort((a, b) => b.levelNumber.compareTo(a.levelNumber));

    final allExits = <(FloorPlan, SafetyMarker)>[];
    for (final floor in floors) {
      for (final exit in floor.detectedExits) {
        allExits.add((floor, exit));
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text('${_building.name} • Exits & Gear')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openMarkerForm(),
        backgroundColor: AppColors.emergencyRed,
        foregroundColor: AppColors.pureWhite,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add Marker'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.softRed,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.exit_to_app_rounded,
                          color: AppColors.emergencyRed,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Available Emergency Exits (${allExits.length})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: AppColors.slateText,
                              ),
                            ),
                            const Text(
                              'Automatically identified across all building floors',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (allExits.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: allExits.take(8).map((entry) {
                        final (floor, exit) = entry;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.softRed,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${floor.badgeLabel}: ${exit.label}',
                            style: const TextStyle(
                              color: AppColors.emergencyRed,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All Categories'),
                  selected: _categoryFilter == null,
                  onSelected: (_) => setState(() => _categoryFilter = null),
                ),
                const SizedBox(width: 8),
                ...SafetyCategory.values.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(category.label),
                      selected: _categoryFilter == category,
                      onSelected: (_) => setState(
                        () => _categoryFilter = _categoryFilter == category
                            ? null
                            : category,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...floors.map((floor) {
            final markers = floor.resolvedMarkers.where((m) {
              return _categoryFilter == null || m.category == _categoryFilter;
            }).toList();

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${floor.badgeLabel} • ${floor.name}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.slateText,
                        ),
                      ),
                      Text(
                        '${floor.detectedExits.length} exits',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.emergencyRed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (markers.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Text(
                          'No markers matching this category on this floor.',
                          style: TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    )
                  else
                    ...markers.map(
                      (marker) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: _categoryColor(marker.category)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    _categoryIcon(marker.category),
                                    color: _categoryColor(marker.category),
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  marker.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.slateText,
                                  ),
                                ),
                                subtitle: Text(
                                  '${marker.category.label} • ${marker.location}'
                                  '${marker.category == SafetyCategory.exit ? (marker.isVerified ? ' • Verified' : ' • Unverified') : ''}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.mutedText,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Edit marker',
                                      onPressed: () => _openMarkerForm(
                                        initialFloor: floor,
                                        existingMarker: marker,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                        color: AppColors.modernBlue,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete marker',
                                      onPressed: () =>
                                          _deleteMarker(floor, marker),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: AppColors.emergencyRed,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (marker.category == SafetyCategory.exit)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed:
                                        marker.isVerified ||
                                            _isMappedExit(floor, marker)
                                        ? () => _toggleExitVerification(
                                            floor,
                                            marker,
                                          )
                                        : null,
                                    icon: Icon(
                                      marker.isVerified
                                          ? Icons.verified_outlined
                                          : Icons.fact_check_outlined,
                                    ),
                                    label: Text(
                                      marker.isVerified
                                          ? 'Mark unverified'
                                          : _isMappedExit(floor, marker)
                                          ? 'Verify mapped exit'
                                          : 'Map exit to verify',
                                    ),
                                  ),
                                ),
                            ],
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

  Color _categoryColor(SafetyCategory category) => switch (category) {
    SafetyCategory.exit => AppColors.emergencyRed,
    SafetyCategory.stairs => AppColors.deepBlue,
    SafetyCategory.extinguisher => AppColors.emergencyRed,
    SafetyCategory.firstAid => AppColors.modernBlue,
    SafetyCategory.fireAlarm => AppColors.emergencyRed,
    SafetyCategory.assemblyPoint => AppColors.modernBlue,
  };

  IconData _categoryIcon(SafetyCategory category) => switch (category) {
    SafetyCategory.exit => Icons.exit_to_app_rounded,
    SafetyCategory.stairs => Icons.stairs_outlined,
    SafetyCategory.extinguisher => Icons.fire_extinguisher_rounded,
    SafetyCategory.firstAid => Icons.medical_services_outlined,
    SafetyCategory.fireAlarm => Icons.campaign_outlined,
    SafetyCategory.assemblyPoint => Icons.groups_outlined,
  };
}

class _MarkerFormResult {
  const _MarkerFormResult({required this.floorId, required this.marker});

  final String floorId;
  final SafetyMarker marker;
}

class _SafetyMarkerFormSheet extends StatefulWidget {
  const _SafetyMarkerFormSheet({
    required this.floors,
    required this.initialFloorId,
    this.existing,
  });

  final List<FloorPlan> floors;
  final String initialFloorId;
  final SafetyMarker? existing;

  @override
  State<_SafetyMarkerFormSheet> createState() => _SafetyMarkerFormSheetState();
}

class _SafetyMarkerFormSheetState extends State<_SafetyMarkerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _selectedFloorId;
  late SafetyCategory _selectedCategory;
  late final TextEditingController _labelController;
  late final TextEditingController _locationController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _selectedFloorId = widget.initialFloorId;
    _selectedCategory = widget.existing?.category ?? SafetyCategory.exit;
    _labelController = TextEditingController(
      text: widget.existing?.label ?? '',
    );
    _locationController = TextEditingController(
      text: widget.existing?.location ?? '',
    );
    _notesController = TextEditingController(
      text: widget.existing?.notes ?? '',
    );
  }

  @override
  void dispose() {
    _labelController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final marker = SafetyMarker(
      id: widget.existing?.id ?? 'mk-${DateTime.now().microsecondsSinceEpoch}',
      category: _selectedCategory,
      label: _labelController.text.trim(),
      location: _locationController.text.trim(),
      row: widget.existing?.row,
      col: widget.existing?.col,
      notes: _notesController.text.trim(),
    );
    Navigator.of(context)
        .pop(_MarkerFormResult(floorId: _selectedFloorId, marker: marker));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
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
                          ? 'Edit Safety Marker'
                          : 'Add Exit or Safety Marker',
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
              DropdownButtonFormField<String>(
                initialValue: _selectedFloorId,
                decoration: const InputDecoration(labelText: 'Floor'),
                items: widget.floors
                    .map(
                      (f) => DropdownMenuItem(
                        value: f.id,
                        child: Text('${f.badgeLabel} • ${f.name}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedFloorId = value);
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'Safety Category',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SafetyCategory.values.map((category) {
                  final selected = category == _selectedCategory;
                  return ChoiceChip(
                    label: Text(category.label),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _selectedCategory = category),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _labelController,
                decoration: const InputDecoration(
                  labelText: 'Marker Name / Label',
                  hintText: 'e.g. East Wing Fire Exit',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a label' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location Description',
                  hintText: 'e.g. Near Elevator Lobby, Wall B',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter location' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(isEdit ? 'Save Changes' : 'Add Marker'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
