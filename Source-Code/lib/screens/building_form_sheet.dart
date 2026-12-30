import 'package:material_ui/material_ui.dart';

import '../l10n/app_translations.dart';
import '../models/building_template.dart';
import '../models/building_profile.dart';
import '../theme/app_theme.dart';

class BuildingFormSheet extends StatefulWidget {
  const BuildingFormSheet({super.key, this.existing});

  final BuildingProfile? existing;

  static Future<BuildingProfile?> show(
    BuildContext context, {
    BuildingProfile? existing,
  }) {
    return showModalBottomSheet<BuildingProfile>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BuildingFormSheet(existing: existing),
    );
  }

  @override
  State<BuildingFormSheet> createState() => _BuildingFormSheetState();
}

class _BuildingFormSheetState extends State<BuildingFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _floorsController;
  late final TextEditingController _occupancyController;
  late final TextEditingController _exitsController;
  late final TextEditingController _notesController;

  late String _selectedType;
  late PlanStatus _selectedStatus;
  BuildingTemplate? _selectedTemplate;

  static const _buildingTypes = [
    'Office',
    'Residential',
    'School',
    'College',
    'Hospital',
    'Warehouse',
    'Laboratory',
    'Retail',
  ];

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _nameController = TextEditingController(text: b?.name ?? '');
    _addressController = TextEditingController(text: b?.address ?? '');
    _floorsController = TextEditingController(text: (b?.floors ?? 2).toString());
    _occupancyController = TextEditingController(text: (b?.maxOccupancy ?? 100).toString());
    _exitsController = TextEditingController(text: (b?.exitCount ?? 2).toString());
    _notesController = TextEditingController(text: b?.notes ?? '');
    _selectedType = (b != null && _buildingTypes.contains(b.type)) ? b.type : 'Office';
    _selectedStatus = b?.planStatus ?? PlanStatus.draft;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _floorsController.dispose();
    _occupancyController.dispose();
    _exitsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _selectTemplate(BuildingTemplate template) {
    setState(() {
      _selectedTemplate = template;
      _selectedType = template.buildingType;
      _floorsController.text = template.floorCount.toString();
      _occupancyController.text = template.occupancy.toString();
      _exitsController.text = template.totalExits.toString();
      _notesController.text = template.emergencyNotes;
    });
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final existing = widget.existing;
    final floors = int.tryParse(_floorsController.text.trim()) ?? 1;
    final occupancy = int.tryParse(_occupancyController.text.trim()) ?? 50;
    final exits = int.tryParse(_exitsController.text.trim()) ?? 2;

    final id = existing?.id ?? 'bld-${DateTime.now().microsecondsSinceEpoch}';
    final existingFloors = existing?.resolvedFloors ?? const <FloorPlan>[];
    final templateFloors = existingFloors.isEmpty
        ? _selectedTemplate?.createFloorPlans(id, floors)
        : null;
    final floorPlans = existingFloors.isNotEmpty
        ? existingFloors
        : templateFloors ?? FloorPlan.generateDefaults(floors, id);

    final profile = BuildingProfile(
      id: id,
      name: _nameController.text.trim(),
      type: _selectedType,
      address: _addressController.text.trim(),
      floors: existingFloors.isNotEmpty ? floorPlans.length : floors,
      maxOccupancy: occupancy,
      exitCount: exits,
      routeCount: existing?.routeCount ?? (exits > 1 ? exits - 1 : 1),
      equipmentCount: existing?.equipmentCount ??
          (templateFloors == null
              ? floors * 2
              : templateFloors.fold(
                  0,
                  (total, floor) => total + floor.equipmentCount,
                )),
      planStatus: _selectedStatus,
      notes: _notesController.text.trim(),
      floorPlans: floorPlans,
      updatedAt: DateTime.now(),
    );

    Navigator.of(context).pop(profile);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderGrey,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                        isEdit ? 'Edit Building Profile' : 'Add Building Profile',
                      ),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.slateText,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.tr('Building Name'),
                  hintText: context.tr('e.g. North Campus Annex'),
                  prefixIcon: const Icon(Icons.apartment_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? context.tr('Enter building name')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.tr('Location / Address'),
                  hintText: context.tr('e.g. 120 Safety Ave'),
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? context.tr('Enter building address')
                    : null,
              ),
              if (!isEdit) ...[
                const SizedBox(height: 14),
                Text(
                  context.tr('Sample Building Templates • Editable'),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.slateText,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'Choose a starter layout, then customize its floor maps before use.',
                  ),
                  style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BuildingTemplate.available.map((template) {
                    final selected = template == _selectedTemplate;
                    return ChoiceChip(
                      label: Text(context.tr('${template.name} template')),
                      selected: selected,
                      selectedColor: AppColors.softBlue,
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.modernBlue
                            : AppColors.slateText,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      onSelected: (_) => _selectTemplate(template),
                    );
                  }).toList(),
                ),
                if (_selectedTemplate != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'This template pre-fills an editable sample map. Customize it before use.',
                    ),
                    style: const TextStyle(
                      color: AppColors.modernBlue,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 14),
              Text(
                context.tr('Building Type'),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.slateText,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _buildingTypes.map((type) {
                  final selected = type == _selectedType;
                  return ChoiceChip(
                    label: Text(context.tr(type)),
                    selected: selected,
                    selectedColor: AppColors.softBlue,
                    labelStyle: TextStyle(
                      color: selected ? AppColors.modernBlue : AppColors.slateText,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    onSelected: (_) => setState(() => _selectedType = type),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _floorsController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.tr('Floors'),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return (n == null || n < 1)
                            ? context.tr('Min 1')
                            : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _occupancyController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.tr('Occupancy'),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return (n == null || n < 1)
                            ? context.tr('Min 1')
                            : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _exitsController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.tr('Exits'),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return (n == null || n < 1)
                            ? context.tr('Min 1')
                            : null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                context.tr('Evacuation Plan Status'),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.slateText,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: PlanStatus.values.map((status) {
                  final selected = status == _selectedStatus;
                  final accent = status == PlanStatus.needsReview
                      ? AppColors.emergencyRed
                      : AppColors.modernBlue;
                  return ChoiceChip(
                    label: Text(context.tr(status.label)),
                    selected: selected,
                    selectedColor: accent.withValues(alpha: 0.14),
                    labelStyle: TextStyle(
                      color: selected ? accent : AppColors.slateText,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    onSelected: (_) => setState(() => _selectedStatus = status),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: context.tr('Emergency Notes (Optional)'),
                  hintText: context.tr(
                    'Assembly point, hazard shutoffs, special access...',
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _save,
                icon: Icon(isEdit ? Icons.save_outlined : Icons.add_business_rounded),
                label: Text(
                  context.tr(
                    isEdit ? 'Save Changes' : 'Save Building Profile',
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
