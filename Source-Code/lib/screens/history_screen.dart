import 'package:material_ui/material_ui.dart';

import '../models/evacuation_plan_history_entry.dart';
import '../services/evacuation_history_service.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _historyService = EvacuationHistoryService();
  late Future<List<EvacuationPlanHistoryEntry>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = _historyService.loadEntries();
  }

  void _reload() {
    setState(() => _historyFuture = _historyService.loadEntries());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Evacuation Plan History'),
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<EvacuationPlanHistoryEntry>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load evacuation plan history: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.emergencyRed),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data!;
          if (entries.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No saved evacuation plans yet. Saved floor maps, routes, and emergency plans will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.mutedText),
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              Text(
                '${entries.length} saved plan versions',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.mutedText,
                ),
              ),
              const SizedBox(height: 10),
              ...entries.map(_HistoryEntryCard.new),
            ],
          );
        },
      ),
    );
  }
}

class _HistoryEntryCard extends StatelessWidget {
  const _HistoryEntryCard(this.entry);

  final EvacuationPlanHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final building = entry.building;
    final date = entry.savedAt.toLocal();
    final timestamp =
        '${date.year}-${_twoDigits(date.month)}-${_twoDigits(date.day)} '
        '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';

    return Card(
      child: ExpansionTile(
        leading: const Icon(
          Icons.history_rounded,
          color: AppColors.modernBlue,
        ),
        title: Text(
          building.name,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.slateText,
          ),
        ),
        subtitle: Text(
          '$timestamp • ${building.emergencyPlans.length} emergency plans • '
          '${building.evacuationRoutes.length} routes',
          style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            '${building.type} • ${building.address} • '
            '${building.resolvedFloors.length} floors',
            style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
          if (building.emergencyPlans.isEmpty &&
              building.evacuationRoutes.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'This version contains floor layout changes but no saved routes or scenario plans.',
                style: TextStyle(color: AppColors.mutedText, fontSize: 12),
              ),
            ),
          ...building.emergencyPlans.map((plan) {
            final routes = building.evacuationRoutes
                .where((route) => plan.routeIds.contains(route.id))
                .toList();
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${plan.scenario.label} Evacuation Plan',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.slateText,
                    ),
                  ),
                  ...routes.map((route) {
                    final floor = building.resolvedFloors
                        .where((item) => item.id == route.floorId)
                        .firstOrNull;
                    final exitLabel = floor == null
                        ? route.exitLabel
                        : route.findExitOnFloor(floor)?.label ?? route.exitLabel;
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${floor?.name ?? 'Floor unavailable'}: '
                        '${route.fromLocation} → $exitLabel',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.slateText,
                        ),
                      ),
                    );
                  }),
                  ...plan.scenario.instructions.map(
                    (instruction) => Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        '• $instruction',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          if (building.emergencyPlans.isEmpty)
            ...building.evacuationRoutes.map((route) {
              final floor = building.resolvedFloors
                  .where((item) => item.id == route.floorId)
                  .firstOrNull;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(route.fromLocation),
                subtitle: Text(
                  '${floor?.name ?? 'Floor unavailable'} → ${route.exitLabel}',
                ),
              );
            }),
        ],
      ),
    );
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
