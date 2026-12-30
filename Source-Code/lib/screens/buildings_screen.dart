import 'package:material_ui/material_ui.dart';

import '../l10n/app_translations.dart';
import '../models/building_profile.dart';
import '../theme/app_theme.dart';
import 'building_details_screen.dart';
import 'building_floors_screen.dart';
import 'building_form_sheet.dart';
import 'exit_management_screen.dart';

class BuildingsScreen extends StatefulWidget {
  const BuildingsScreen({
    super.key,
    required this.buildings,
    required this.onAddBuilding,
    required this.onUpdateBuilding,
    required this.onDeleteBuilding,
  });

  final List<BuildingProfile> buildings;
  final ValueChanged<BuildingProfile> onAddBuilding;
  final ValueChanged<BuildingProfile> onUpdateBuilding;
  final ValueChanged<String> onDeleteBuilding;

  @override
  State<BuildingsScreen> createState() => _BuildingsScreenState();
}

class _BuildingsScreenState extends State<BuildingsScreen> {
  String _query = '';
  PlanStatus? _statusFilter;

  Future<void> _openAddForm() async {
    final created = await BuildingFormSheet.show(context);
    if (created != null) {
      widget.onAddBuilding(created);
    }
  }

  Future<void> _openEditForm(BuildingProfile building) async {
    final updated = await BuildingFormSheet.show(context, existing: building);
    if (updated != null) {
      widget.onUpdateBuilding(updated);
    }
  }

  void _openFloors(BuildingProfile building) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuildingFloorsScreen(
          building: building,
          onUpdateBuilding: widget.onUpdateBuilding,
        ),
      ),
    );
  }

  void _openExitManagement(BuildingProfile building) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExitManagementScreen(
          building: building,
          onUpdateBuilding: widget.onUpdateBuilding,
        ),
      ),
    );
  }

  void _showBuildingDetails(BuildingProfile building) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuildingDetailsScreen(
          building: building,
          onUpdateBuilding: widget.onUpdateBuilding,
          onDeleteBuilding: widget.onDeleteBuilding,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.buildings.where((b) {
      final matchesQuery = _query.isEmpty ||
          b.name.toLowerCase().contains(_query) ||
          b.address.toLowerCase().contains(_query) ||
          b.type.toLowerCase().contains(_query);
      final matchesStatus = _statusFilter == null || b.planStatus == _statusFilter;
      return matchesQuery && matchesStatus;
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddForm,
        backgroundColor: AppColors.modernBlue,
        foregroundColor: AppColors.pureWhite,
        icon: const Icon(Icons.add_business_rounded),
        label: Text(context.tr('Add Building')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
          children: [
            Text(
              context.tr('Building Profiles'),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.slateText,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr(
                'Manage multiple buildings, occupancy limits, and evacuation plan readiness.',
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedText,
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: context.tr(
                  'Search buildings by name, type, or address...',
                ),
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: Text(
                      '${context.tr('All')} (${widget.buildings.length})',
                    ),
                    selected: _statusFilter == null,
                    onSelected: (_) => setState(() => _statusFilter = null),
                  ),
                  const SizedBox(width: 8),
                  ...PlanStatus.values.map((status) {
                    final count = widget.buildings.where((b) => b.planStatus == status).length;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(
                          '${context.tr(status.label)} ($count)',
                        ),
                        selected: _statusFilter == status,
                        onSelected: (_) => setState(
                          () => _statusFilter = _statusFilter == status ? null : status,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      const Icon(Icons.domain_disabled_rounded, size: 44, color: AppColors.mutedText),
                      const SizedBox(height: 12),
                      Text(
                        context.tr(
                          widget.buildings.isEmpty
                              ? 'No building profiles yet'
                              : 'No matching buildings found',
                        ),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.tr(
                          'Add a building profile to start organizing exits and evacuation routes.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.mutedText),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _openAddForm,
                        icon: const Icon(Icons.add_business_rounded),
                        label: Text(context.tr('Add Building Profile')),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...filtered.map(
                (building) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _BuildingCard(
                    building: building,
                    onTap: () => _showBuildingDetails(building),
                    onFloors: () => _openFloors(building),
                    onExits: () => _openExitManagement(building),
                    onEdit: () => _openEditForm(building),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BuildingCard extends StatelessWidget {
  const _BuildingCard({
    required this.building,
    required this.onTap,
    required this.onFloors,
    required this.onExits,
    required this.onEdit,
  });

  final BuildingProfile building;
  final VoidCallback onTap;
  final VoidCallback onFloors;
  final VoidCallback onExits;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final (badgeColor, badgeBg) = switch (building.planStatus) {
      PlanStatus.verified => (AppColors.modernBlue, AppColors.softBlue),
      PlanStatus.needsReview => (AppColors.emergencyRed, AppColors.softRed),
      PlanStatus.draft => (AppColors.mutedText, AppColors.lightGrey),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
                      color: AppColors.softBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.apartment_rounded, color: AppColors.modernBlue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          building.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.slateText,
                          ),
                        ),
                        Text(
                          '${building.type} • ${building.address}',
                          style: const TextStyle(color: AppColors.mutedText, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      building.planStatus.label,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${building.floors} Floors • ${building.maxOccupancy} Max • ${building.exitCount} Exits • ${building.routeCount} Routes',
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Manage exits & gear',
                    onPressed: onExits,
                    icon: const Icon(Icons.exit_to_app_rounded, size: 20, color: AppColors.emergencyRed),
                  ),
                  IconButton(
                    tooltip: 'Manage floors',
                    onPressed: onFloors,
                    icon: const Icon(Icons.layers_outlined, size: 20, color: AppColors.modernBlue),
                  ),
                  IconButton(
                    tooltip: 'Edit building',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.modernBlue),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
