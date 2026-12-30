import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/evacuation_logo.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.user,
    required this.onNavigateTab,
    required this.onLogout,
  });

  final UserAccount? user;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final firstName = (user?.name.trim().split(' ').firstOrNull ?? 'Safety Lead');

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
                      'Hello, $firstName',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.slateText,
                          ),
                    ),
                    Text(
                      'Emergency Preparedness Dashboard',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedText,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
              IconButton.outlined(
                tooltip: 'Sign out',
                onPressed: onLogout,
                style: IconButton.styleFrom(
                  side: const BorderSide(color: AppColors.borderGrey),
                  backgroundColor: AppColors.pureWhite,
                ),
                icon: const Icon(Icons.logout_rounded, size: 20, color: AppColors.slateText),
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
                  child: const Text(
                    'PLAN SAFE. EVACUATE SMART.',
                    style: TextStyle(
                      color: AppColors.pureWhite,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Building Evacuation Readiness',
                  style: TextStyle(
                    color: AppColors.pureWhite,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Manage floor layouts, mark exits and safety equipment, and verify clear evacuation routes.',
                  style: TextStyle(color: Colors.white70, height: 1.4),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => onNavigateTab(1),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.pureWhite,
                          foregroundColor: AppColors.modernBlue,
                          minimumSize: const Size(0, 46),
                        ),
                        icon: const Icon(Icons.apartment_rounded, size: 18),
                        label: const Text('Buildings'),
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
                        label: const Text('Exit Routes'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: const [
              Expanded(
                child: _MetricCard(
                  label: 'Buildings',
                  value: '3',
                  icon: Icons.domain_rounded,
                  accent: AppColors.modernBlue,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  label: 'Marked Exits',
                  value: '12',
                  icon: Icons.exit_to_app_rounded,
                  accent: AppColors.emergencyRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: const [
              Expanded(
                child: _MetricCard(
                  label: 'Safe Routes',
                  value: '8',
                  icon: Icons.route_rounded,
                  accent: AppColors.modernBlue,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  label: 'Safety Gear',
                  value: '18',
                  icon: Icons.fire_extinguisher_rounded,
                  accent: AppColors.emergencyRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Quick Actions',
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
                title: 'Add Building',
                subtitle: 'Layouts & floors',
                accent: AppColors.modernBlue,
                onTap: () => onNavigateTab(1),
              ),
              _ActionTile(
                icon: Icons.door_front_door_outlined,
                title: 'Mark Exits',
                subtitle: 'Stairs & doors',
                accent: AppColors.emergencyRed,
                onTap: () => onNavigateTab(1),
              ),
              _ActionTile(
                icon: Icons.alt_route_rounded,
                title: 'Create Route',
                subtitle: 'Safe exit paths',
                accent: AppColors.modernBlue,
                onTap: () => onNavigateTab(2),
              ),
              _ActionTile(
                icon: Icons.picture_as_pdf_outlined,
                title: 'Export Plan',
                subtitle: 'PDF & share',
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
                'Active Building Plans',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.slateText,
                    ),
              ),
              TextButton(
                onPressed: () => onNavigateTab(1),
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const _BuildingSummaryCard(
            name: 'Main Corporate Tower',
            details: '6 Floors • 5 Exits • 4 Routes',
            verified: true,
          ),
          const SizedBox(height: 10),
          const _BuildingSummaryCard(
            name: 'East Wing Research Lab',
            details: '3 Floors • 4 Exits • 2 Routes',
            verified: true,
          ),
          const SizedBox(height: 10),
          const _BuildingSummaryCard(
            name: 'Logistics Warehouse B',
            details: '2 Floors • 3 Exits • 2 Routes',
            verified: false,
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
    required this.name,
    required this.details,
    required this.verified,
  });

  final String name;
  final String details;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final badgeColor = verified ? AppColors.modernBlue : AppColors.emergencyRed;
    final badgeBg = verified ? AppColors.softBlue : AppColors.softRed;

    return Card(
      child: ListTile(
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
          name,
          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.slateText),
        ),
        subtitle: Text(details, style: const TextStyle(color: AppColors.mutedText)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            verified ? 'Verified' : 'Review',
            style: TextStyle(
              color: badgeColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
