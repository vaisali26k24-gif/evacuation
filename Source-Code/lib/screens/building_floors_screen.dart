import 'package:material_ui/material_ui.dart';

import '../models/building_profile.dart';
import '../theme/app_theme.dart';
import 'floor_layout_screen.dart';

class BuildingFloorsScreen extends StatefulWidget {
  const BuildingFloorsScreen({
    super.key,
    required this.building,
    required this.onUpdateBuilding,
  });

  final BuildingProfile building;
  final ValueChanged<BuildingProfile> onUpdateBuilding;

  @override
  State<BuildingFloorsScreen> createState() => _BuildingFloorsScreenState();
}

class _BuildingFloorsScreenState extends State<BuildingFloorsScreen> {
  late BuildingProfile _building;

  @override
  void initState() {
    super.initState();
    _building = widget.building;
  }

  List<FloorPlan> get _sortedFloors {
    final list = List<FloorPlan>.from(_building.resolvedFloors);
    list.sort((a, b) => b.levelNumber.compareTo(a.levelNumber));
    return list;
  }

  Future<void> _openAddFloorDialog() async {
    final nextLevel = _building.resolvedFloors.isEmpty
        ? 1
        : _building.resolvedFloors
                .map((f) => f.levelNumber)
                .reduce((a, b) => a > b ? a : b) +
            1;

    final created = await showModalBottomSheet<FloorPlan>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddFloorSheet(
        buildingId: _building.id,
        suggestedLevel: nextLevel,
      ),
    );

    if (created != null) {
      final updatedFloors = [..._building.resolvedFloors, created];
      final updated = _building.copyWith(
        floors: updatedFloors.length,
        floorPlans: updatedFloors,
        updatedAt: DateTime.now(),
      );
      setState(() => _building = updated);
      widget.onUpdateBuilding(updated);
    }
  }

  void _removeFloor(FloorPlan floor) {
    final current = _building.resolvedFloors;
    if (current.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A building must have at least one floor.')),
      );
      return;
    }
    final updatedFloors = current.where((f) => f.id != floor.id).toList();
    final updated = _building.copyWith(
      floors: updatedFloors.length,
      floorPlans: updatedFloors,
      updatedAt: DateTime.now(),
    );
    setState(() => _building = updated);
    widget.onUpdateBuilding(updated);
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

  @override
  Widget build(BuildContext context) {
    final floors = _sortedFloors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('${_building.name} • Floors'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddFloorDialog,
        backgroundColor: AppColors.modernBlue,
        foregroundColor: AppColors.pureWhite,
        icon: const Icon(Icons.layers_outlined),
        label: const Text('Add Floor'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.softBlue,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.apartment_rounded, color: AppColors.modernBlue),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _building.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppColors.slateText,
                          ),
                        ),
                        Text(
                          '${_building.type} • ${floors.length} Floors configured',
                          style: const TextStyle(color: AppColors.mutedText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...floors.map(
            (floor) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  onTap: () => _openFloorLayout(floor),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    width: 44,
                    height: 44,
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
                    style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Floor plan layout',
                        onPressed: () => _openFloorLayout(floor),
                        icon: const Icon(Icons.grid_on_rounded, color: AppColors.modernBlue),
                      ),
                      IconButton(
                        tooltip: 'Remove floor',
                        onPressed: () => _removeFloor(floor),
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.emergencyRed),
                      ),
                    ],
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

class _AddFloorSheet extends StatefulWidget {
  const _AddFloorSheet({
    required this.buildingId,
    required this.suggestedLevel,
  });

  final String buildingId;
  final int suggestedLevel;

  @override
  State<_AddFloorSheet> createState() => _AddFloorSheetState();
}

class _AddFloorSheetState extends State<_AddFloorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _levelController;
  late final TextEditingController _nameController;
  final _zonesController = TextEditingController();
  final _exitsController = TextEditingController(text: '2');
  final _gearController = TextEditingController(text: '2');

  @override
  void initState() {
    super.initState();
    _levelController = TextEditingController(text: widget.suggestedLevel.toString());
    _nameController = TextEditingController(text: 'Floor ${widget.suggestedLevel}');
  }

  @override
  void dispose() {
    _levelController.dispose();
    _nameController.dispose();
    _zonesController.dispose();
    _exitsController.dispose();
    _gearController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final level = int.tryParse(_levelController.text.trim()) ?? widget.suggestedLevel;
    final exits = int.tryParse(_exitsController.text.trim()) ?? 2;
    final gear = int.tryParse(_gearController.text.trim()) ?? 2;

    Navigator.of(context).pop(
      FloorPlan(
        id: '${widget.buildingId}-fl-${DateTime.now().microsecondsSinceEpoch}',
        levelNumber: level,
        name: _nameController.text.trim(),
        zoneSummary: _zonesController.text.trim(),
        exitCount: exits,
        equipmentCount: gear,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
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
                      'Add Floor',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: TextFormField(
                      controller: _levelController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Level #'),
                      validator: (v) =>
                          int.tryParse((v ?? '').trim()) == null ? 'Number' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Floor Name',
                        hintText: 'e.g. 3rd Floor - Labs',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Enter floor name' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _zonesController,
                decoration: const InputDecoration(
                  labelText: 'Zones / Rooms (Optional)',
                  hintText: 'e.g. East Wing, Server Room, Conference Hall',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _exitsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Exits'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _gearController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Safety Gear'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Save Floor'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
