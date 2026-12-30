import 'package:material_ui/material_ui.dart';

import '../models/building_profile.dart';
import '../theme/app_theme.dart';

class FloorLayoutScreen extends StatefulWidget {
  const FloorLayoutScreen({
    super.key,
    required this.buildingName,
    required this.floor,
    required this.onSaveFloor,
  });

  final String buildingName;
  final FloorPlan floor;
  final ValueChanged<FloorPlan> onSaveFloor;

  @override
  State<FloorLayoutScreen> createState() => _FloorLayoutScreenState();
}

class _FloorLayoutScreenState extends State<FloorLayoutScreen> {
  static const int _cols = 8;
  static const int _rows = 6;

  late List<LayoutCellType> _cells;
  LayoutCellType _activeTool = LayoutCellType.exit;
  bool _isUploadTab = false;

  late final TextEditingController _fileNameController;
  late final TextEditingController _fileSourceController;

  static const _sampleBlueprints = [
    ('office_wing_blueprint.png', 'Standard Office Wing (PNG • 2400x1600)'),
    ('campus_floor_cad.pdf', 'Campus Architectural Plan (PDF • A3)'),
    ('warehouse_bay_map.svg', 'Open Bay Evacuation Blueprint (SVG)'),
  ];

  @override
  void initState() {
    super.initState();
    final total = _cols * _rows;
    if (widget.floor.layoutCells.length == total) {
      _cells = List<LayoutCellType>.from(widget.floor.layoutCells);
    } else {
      _cells = List<LayoutCellType>.filled(total, LayoutCellType.empty);
    }
    _fileNameController = TextEditingController(
      text: widget.floor.uploadedPlanName ?? '',
    );
    _fileSourceController = TextEditingController(
      text: widget.floor.uploadedPlanSource ?? '',
    );
    _isUploadTab =
        widget.floor.hasUploadedPlan && !widget.floor.hasManualLayout;
  }

  @override
  void dispose() {
    _fileNameController.dispose();
    _fileSourceController.dispose();
    super.dispose();
  }

  void _applyTemplateGrid() {
    final next = List<LayoutCellType>.filled(
      _cols * _rows,
      LayoutCellType.corridor,
    );
    for (var c = 0; c < _cols; c++) {
      next[c] = LayoutCellType.wall;
      next[(_rows - 1) * _cols + c] = LayoutCellType.wall;
    }
    for (var r = 0; r < _rows; r++) {
      next[r * _cols] = LayoutCellType.wall;
      next[r * _cols + (_cols - 1)] = LayoutCellType.wall;
    }
    next[2 * _cols] = LayoutCellType.exit;
    next[3 * _cols + (_cols - 1)] = LayoutCellType.exit;
    next[1 * _cols + 1] = LayoutCellType.stairs;
    next[1 * _cols + 3] = LayoutCellType.room;
    next[1 * _cols + 4] = LayoutCellType.room;
    next[4 * _cols + 6] = LayoutCellType.extinguisher;
    next[1 * _cols + 6] = LayoutCellType.firstAid;
    next[4 * _cols + 1] = LayoutCellType.fireAlarm;
    next[4 * _cols + 3] = LayoutCellType.room;
    next[4 * _cols + 4] = LayoutCellType.room;
    next[2 * _cols + 4] = LayoutCellType.assemblyPoint;
    setState(() => _cells = next);
  }

  void _clearGrid() {
    setState(() {
      _cells = List<LayoutCellType>.filled(_cols * _rows, LayoutCellType.empty);
    });
  }

  void _attachSampleBlueprint(String name, String source) {
    setState(() {
      _fileNameController.text = name;
      _fileSourceController.text = source;
    });
  }

  void _clearUploadedPlan() {
    setState(() {
      _fileNameController.clear();
      _fileSourceController.clear();
    });
  }

  List<SafetyMarker> _buildMarkersFromGrid() {
    final gridMarkers = <SafetyMarker>[];
    for (var i = 0; i < _cells.length; i++) {
      final category = _cells[i].toSafetyCategory;
      if (category == null) continue;
      final r = (i ~/ _cols) + 1;
      final c = (i % _cols) + 1;
      gridMarkers.add(
        SafetyMarker(
          id: '${widget.floor.id}-grid-$r-$c',
          category: category,
          label: '${category.label} (R$r, C$c)',
          location: '${widget.floor.name} • Row $r, Col $c',
          row: r,
          col: c,
          isVerified:
              widget.floor.markers
                  .where(
                    (marker) => marker.id == '${widget.floor.id}-grid-$r-$c',
                  )
                  .firstOrNull
                  ?.isVerified ??
              false,
        ),
      );
    }

    if (gridMarkers.isEmpty) {
      return widget.floor.resolvedMarkers;
    }

    final customNonGrid = widget.floor.markers
        .where((m) => m.row == null || m.col == null)
        .toList();
    return [...gridMarkers, ...customNonGrid];
  }

  void _save() {
    final markers = _buildMarkersFromGrid();
    final exitCount = markers
        .where((m) => m.category == SafetyCategory.exit)
        .length;
    final gearCount = markers
        .where((m) => m.category != SafetyCategory.exit)
        .length;
    final cleanName = _fileNameController.text.trim();
    final cleanSource = _fileSourceController.text.trim();

    final updated = widget.floor.copyWith(
      uploadedPlanName: cleanName.isEmpty ? null : cleanName,
      uploadedPlanSource: cleanSource.isEmpty ? null : cleanSource,
      clearUploadedPlan: cleanName.isEmpty,
      layoutCols: _cols,
      layoutRows: _rows,
      layoutCells: _cells,
      markers: markers,
      exitCount: exitCount > 0 ? exitCount : widget.floor.exitCount,
      equipmentCount: gearCount > 0 ? gearCount : widget.floor.equipmentCount,
    );

    widget.onSaveFloor(updated);
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final placedExits = <String>[];
    var safetyGearCount = 0;
    for (var i = 0; i < _cells.length; i++) {
      final cat = _cells[i].toSafetyCategory;
      if (cat == null) continue;
      if (cat == SafetyCategory.exit) {
        final r = (i ~/ _cols) + 1;
        final c = (i % _cols) + 1;
        placedExits.add('R$r, C$c');
      } else {
        safetyGearCount++;
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('${widget.floor.name} • Floor Plan'),
        actions: [
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded),
            label: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderGrey),
            ),
            child: Row(
              children: [
                _ModeButton(
                  label: 'Create Layout Manually',
                  icon: Icons.grid_on_rounded,
                  selected: !_isUploadTab,
                  onTap: () => setState(() => _isUploadTab = false),
                ),
                _ModeButton(
                  label: 'Upload Floor Plan',
                  icon: Icons.upload_file_rounded,
                  selected: _isUploadTab,
                  onTap: () => setState(() => _isUploadTab = true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (widget.floor.layoutTemplateName != null) ...[
            Card(
              color: AppColors.softBlue,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.edit_location_alt_outlined,
                      color: AppColors.modernBlue,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Editable sample layout • '
                        '${widget.floor.layoutTemplateName} template. '
                        'Customize this map to match the actual floor.',
                        style: const TextStyle(
                          color: AppColors.slateText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (!_isUploadTab) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Safety Markers & Layout Tools',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.slateText,
                          ),
                        ),
                        Row(
                          children: [
                            TextButton(
                              onPressed: _applyTemplateGrid,
                              child: const Text('Sample'),
                            ),
                            TextButton(
                              onPressed: _clearGrid,
                              child: const Text('Clear'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: LayoutCellType.values.map((tool) {
                        final selected = tool == _activeTool;
                        final color = _cellColor(tool);
                        return ChoiceChip(
                          avatar: Icon(_cellIcon(tool), size: 16, color: color),
                          label: Text(tool.label),
                          selected: selected,
                          selectedColor: color.withValues(alpha: 0.16),
                          onSelected: (_) => setState(() => _activeTool = tool),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tap cells to place rooms, corridors, exits & safety gear '
                      '(${_cols}x$_rows)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.mutedText,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AspectRatio(
                      aspectRatio: _cols / _rows,
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: _cols,
                              crossAxisSpacing: 4,
                              mainAxisSpacing: 4,
                            ),
                        itemCount: _cols * _rows,
                        itemBuilder: (context, index) {
                          final cell = _cells[index];
                          final bg = cell == LayoutCellType.empty
                              ? AppColors.lightGrey
                              : _cellColor(cell).withValues(alpha: 0.22);
                          return InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () =>
                                setState(() => _cells[index] = _activeTool),
                            child: Container(
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: cell == LayoutCellType.empty
                                      ? AppColors.borderGrey
                                      : _cellColor(cell),
                                ),
                              ),
                              child: cell == LayoutCellType.empty
                                  ? null
                                  : Icon(
                                      _cellIcon(cell),
                                      size: 16,
                                      color: _cellColor(cell),
                                    ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _LayoutLegendItem(
                          icon: Icons.meeting_room_outlined,
                          color: AppColors.deepBlue,
                          label: 'Room',
                        ),
                        _LayoutLegendItem(
                          icon: Icons.linear_scale_rounded,
                          color: AppColors.modernBlue,
                          label: 'Corridor',
                        ),
                        _LayoutLegendItem(
                          icon: Icons.stairs_outlined,
                          color: AppColors.deepBlue,
                          label: 'Staircase',
                        ),
                        _LayoutLegendItem(
                          icon: Icons.exit_to_app_rounded,
                          color: AppColors.emergencyRed,
                          label: 'Emergency Exit',
                        ),
                        _LayoutLegendItem(
                          icon: Icons.groups_outlined,
                          color: AppColors.modernBlue,
                          label: 'Assembly Point',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Auto-Detected Exits & Safety Gear',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.slateText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      placedExits.isEmpty
                          ? 'No exit markers placed on grid yet (using ${widget.floor.exitCount} default exits).'
                          : 'Detected ${placedExits.length} Exits (${placedExits.join(', ')}) • $safetyGearCount Safety Gear markers',
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.softBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.upload_file_rounded,
                            color: AppColors.modernBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Attach Floor Plan File',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: AppColors.slateText,
                                ),
                              ),
                              Text(
                                'Upload a PNG, PDF, or SVG blueprint for this floor.',
                                style: TextStyle(
                                  color: AppColors.mutedText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _fileNameController,
                      decoration: const InputDecoration(
                        labelText: 'Floor Plan File Name',
                        hintText: 'e.g. floor_1_blueprint.png',
                        prefixIcon: Icon(Icons.insert_drive_file_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _fileSourceController,
                      decoration: const InputDecoration(
                        labelText: 'File Path or Blueprint Notes',
                        hintText: 'e.g. /documents/floor_1_blueprint.png',
                        prefixIcon: Icon(Icons.folder_open_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Quick Blueprint Presets',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: AppColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._sampleBlueprints.map(
                      (bp) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton.icon(
                          onPressed: () => _attachSampleBlueprint(bp.$1, bp.$2),
                          icon: const Icon(
                            Icons.description_outlined,
                            size: 18,
                          ),
                          label: Text(bp.$1),
                        ),
                      ),
                    ),
                    if (_fileNameController.text.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.softBlue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.modernBlue,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Attached: ${_fileNameController.text.trim()}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.deepBlue,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _clearUploadedPlan,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save Floor Plan'),
          ),
        ],
      ),
    );
  }

  Color _cellColor(LayoutCellType type) {
    return switch (type) {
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
  }

  IconData _cellIcon(LayoutCellType type) {
    return switch (type) {
      LayoutCellType.empty => Icons.backspace_outlined,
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
  }
}

class _LayoutLegendItem extends StatelessWidget {
  const _LayoutLegendItem({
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
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.softBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.modernBlue : AppColors.mutedText,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppColors.modernBlue
                        : AppColors.mutedText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
