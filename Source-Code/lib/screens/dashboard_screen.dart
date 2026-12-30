import 'package:material_ui/material_ui.dart';

import '../l10n/app_translations.dart';
import '../models/building_profile.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/evacuation_logo.dart';
import '../widgets/profile_avatar.dart';
import 'building_details_screen.dart';
import 'building_form_sheet.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.user,
    required this.buildings,
    required this.onAddBuilding,
    required this.onUpdateBuilding,
    required this.onDeleteBuilding,
    required this.onNavigateTab,
    required this.onOpenProfile,
  });

  final UserAccount? user;
  final List<BuildingProfile> buildings;
  final ValueChanged<BuildingProfile> onAddBuilding;
  final ValueChanged<BuildingProfile> onUpdateBuilding;
  final ValueChanged<String> onDeleteBuilding;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenProfile;

  Future<void> _openAddBuilding(BuildContext context) async {
    final created = await BuildingFormSheet.show(context);
    if (created != null) {
      onAddBuilding(created);
    }
  }

  void _openBuildingDetails(BuildContext context, BuildingProfile building) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuildingDetailsScreen(
          building: building,
          onUpdateBuilding: onUpdateBuilding,
          onDeleteBuilding: onDeleteBuilding,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firstName = (user?.name.trim().split(' ').firstOrNull ?? 'Safety Lead');
    final totalExits = buildings.fold<int>(0, (sum, b) => sum + b.exitCount);
    final totalRoutes = buildings.fold<int>(0, (sum, b) => sum + b.routeCount);
    final totalGear = buildings.fold<int>(0, (sum, b) => sum + b.equipmentCount);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Row(
            children: [
              const EvacuationLogo(size: 42, showText: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${context.tr('Hello')}, $firstName',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.slateText,
                          ),
                    ),
                    Text(
                      context.tr('Emergency Preparedness Dashboard'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedText,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: onOpenProfile,
                child: Tooltip(
                  message: context.tr('Profile & Settings'),
                  child: ProfileAvatar(
                    name: user?.name ?? 'Safety Lead',
                    avatarId: user?.avatarId ?? 0,
                    radius: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.modernBlue, AppColors.deepBlue],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppColors.modernBlue.withValues(alpha: 0.24),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.emergencyRed,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    context.tr('PLAN SAFE. EVACUATE SMART.'),
                    style: TextStyle(
                      color: AppColors.pureWhite,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  context.tr('Building Evacuation Readiness'),
                  style: TextStyle(
                    color: AppColors.pureWhite,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'Manage building profiles, mark exits and safety equipment, and verify clear evacuation routes.',
                  ),
                  style: TextStyle(color: Colors.white70, height: 1.4),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _openAddBuilding(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.pureWhite,
                          foregroundColor: AppColors.modernBlue,
                          minimumSize: const Size(0, 46),
                        ),
                        icon: const Icon(Icons.add_business_rounded, size: 18),
                        label: Text(context.tr('New Building')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => onNavigateTab(2),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.emergencyRed,
                          foregroundColor: AppColors.pureWhite,
                          minimumSize: const Size(0, 46),
                        ),
                        icon: const Icon(Icons.alt_route_rounded, size: 18),
                        label: Text(context.tr('Exit Routes')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: context.tr('Buildings'),
                  value: '${buildings.length}',
                  icon: Icons.domain_rounded,
                  accent: AppColors.modernBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  label: context.tr('Marked Exits'),
                  value: '$totalExits',
                  icon: Icons.exit_to_app_rounded,
                  accent: AppColors.emergencyRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: context.tr('Safe Routes'),
                  value: '$totalRoutes',
                  icon: Icons.route_rounded,
                  accent: AppColors.modernBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  label: context.tr('Safety Gear'),
                  value: '$totalGear',
                  icon: Icons.fire_extinguisher_rounded,
                  accent: AppColors.emergencyRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            context.tr('Quick Actions'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.slateText,
                ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              _ActionTile(
                icon: Icons.add_business_rounded,
                title: context.tr('Add Building'),
                subtitle: context.tr('Layouts & floors'),
                accent: AppColors.modernBlue,
                onTap: () => _openAddBuilding(context),
              ),
              _ActionTile(
                icon: Icons.door_front_door_outlined,
                title: context.tr('Manage Buildings'),
                subtitle: context.tr('Profiles & exits'),
                accent: AppColors.emergencyRed,
                onTap: () => onNavigateTab(1),
              ),
              _ActionTile(
                icon: Icons.alt_route_rounded,
                title: context.tr('Create Route'),
                subtitle: context.tr('Safe exit paths'),
                accent: AppColors.modernBlue,
                onTap: () => onNavigateTab(2),
              ),
              _ActionTile(
                icon: Icons.picture_as_pdf_outlined,
                title: context.tr('Export Plan'),
                subtitle: context.tr('PDF & share'),
                accent: AppColors.emergencyRed,
                onTap: () => onNavigateTab(3),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('Active Building Plans'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.slateText,
                    ),
              ),
              TextButton(
                onPressed: () => onNavigateTab(1),
                child: Text(context.tr('Manage all')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (buildings.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      context.tr('No buildings added yet.'),
                      style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.slateText),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _openAddBuilding(context),
                      icon: const Icon(Icons.add_business_rounded),
                      label: Text(context.tr('Add First Building')),
                    ),
                  ],
                ),
              ),
            )
          else
            ...buildings.take(4).map(
                  (building) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _BuildingSummaryCard(
                      building: building,
                      onTap: () => _openBuildingDetails(context, building),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.slateText,
                      ),
                ),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.slateText,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.mutedText,
                    ),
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

class _BuildingSummaryCard extends StatelessWidget {
  const _BuildingSummaryCard({
    required this.building,
    required this.onTap,
  });

  final BuildingProfile building;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (badgeColor, badgeBg) = switch (building.planStatus) {
      PlanStatus.verified => (AppColors.modernBlue, AppColors.softBlue),
      PlanStatus.needsReview => (AppColors.emergencyRed, AppColors.softRed),
      PlanStatus.draft => (AppColors.mutedText, AppColors.lightGrey),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            onTap: onTap,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.lightGrey,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.apartment_rounded, color: AppColors.modernBlue),
            ),
            title: Text(
              building.name,
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.slateText),
            ),
            subtitle: Text(
              '${building.address}\n${building.type} • ${building.maxOccupancy} max occupants\n'
              '${building.resolvedFloors.length} Floors • ${building.exitCount} Exits • '
              '${building.routeCount} Routes',
              style: const TextStyle(color: AppColors.mutedText),
            ),
            isThreeLine: true,
            trailing: Container(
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
          ),
          if (building.emergencyPlans.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Emergency plans: ${building.emergencyPlans.map((plan) => '${plan.scenario.label} (${plan.routeIds.length} routes)').join(' • ')}',
                  style: const TextStyle(
                    color: AppColors.deepBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ExpansionTile(
            title: const Text(
              'Floor-wise exits & safety equipment',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            children: building.resolvedFloors.map((floor) {
              final exits = floor.detectedExits;
              final equipment = floor.resolvedMarkers
                  .where((marker) => marker.category != SafetyCategory.exit)
                  .toList();
              return ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 15,
                  backgroundColor: AppColors.softBlue,
                  child: Text(
                    floor.badgeLabel,
                    style: const TextStyle(
                      color: AppColors.modernBlue,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(floor.name),
                subtitle: Text(
                  '${exits.length} exits • ${equipment.length} safety items\n'
                  'Exits: ${exits.isEmpty ? 'None' : exits.map((marker) => marker.label).join(', ')}\n'
                  'Equipment: ${equipment.isEmpty ? 'None' : equipment.map((marker) => marker.label).join(', ')}',
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
