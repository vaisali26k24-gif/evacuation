import '../models/building_profile.dart';

enum EvacuationIssueSeverity { critical, warning }

class EvacuationAnalysisIssue {
  const EvacuationAnalysisIssue({
    required this.title,
    required this.details,
    required this.severity,
    this.floorName,
  });

  final String title;
  final String details;
  final EvacuationIssueSeverity severity;
  final String? floorName;
}

class EvacuationAnalysisService {
  const EvacuationAnalysisService();

  List<EvacuationAnalysisIssue> analyze(BuildingProfile building) {
    final issues = <EvacuationAnalysisIssue>[];
    final floors = building.resolvedFloors;
    final floorIds = floors.map((floor) => floor.id).toSet();
    final routesByFloor = <String, List<EvacuationRoutePlan>>{};
    for (final route in building.evacuationRoutes) {
      routesByFloor.putIfAbsent(route.floorId, () => []).add(route);
      if (!floorIds.contains(route.floorId)) {
        issues.add(
          EvacuationAnalysisIssue(
            title: 'Route references a missing floor',
            details:
                '"${route.fromLocation}" is linked to a floor that no longer exists.',
            severity: EvacuationIssueSeverity.critical,
          ),
        );
      }
    }

    var mappedExitCount = 0;
    for (final floor in floors) {
      final floorRoutes = routesByFloor[floor.id] ?? const [];
      final hasGrid = floor.layoutRows > 0 &&
          floor.layoutCols > 0 &&
          floor.layoutCells.length == floor.layoutRows * floor.layoutCols;
      final mappedGridExits = hasGrid
          ? floor.layoutCells.where((cell) => cell == LayoutCellType.exit).length
          : 0;
      final mappedExitMarkers = floor.markers
          .where(
            (marker) =>
                marker.category == SafetyCategory.exit &&
                marker.row != null &&
                marker.col != null,
          )
          .length;
      final mappedFloorExitCount = mappedGridExits > mappedExitMarkers
          ? mappedGridExits
          : mappedExitMarkers;
      mappedExitCount += mappedFloorExitCount;

      if (!floor.hasManualLayout || !hasGrid) {
        issues.add(
          EvacuationAnalysisIssue(
            title: 'Floor layout is missing or incomplete',
            details:
                'Add a complete floor map before relying on automatic route checks.',
            severity: EvacuationIssueSeverity.warning,
            floorName: floor.name,
          ),
        );
      }

      if (mappedGridExits == 0 && mappedExitMarkers == 0) {
        issues.add(
          EvacuationAnalysisIssue(
            title: 'Emergency exit information is missing',
            details:
                'Map at least one exit and confirm its location on this floor.',
            severity: EvacuationIssueSeverity.critical,
            floorName: floor.name,
          ),
        );
      } else if (mappedGridExits != mappedExitMarkers) {
        issues.add(
          EvacuationAnalysisIssue(
            title: 'Exit map and exit records do not match',
            details:
                'Confirm every mapped exit has a matching exit record and position.',
            severity: EvacuationIssueSeverity.warning,
            floorName: floor.name,
          ),
        );
      }
      if (mappedFloorExitCount == 1) {
        issues.add(
          EvacuationAnalysisIssue(
            title: 'No alternate exit is mapped',
            details:
                'Add and verify an alternative exit for this floor when available.',
            severity: EvacuationIssueSeverity.warning,
            floorName: floor.name,
          ),
        );
      }

      final hasAssemblyPoint = floor.markers.any(
            (marker) => marker.category == SafetyCategory.assemblyPoint,
          ) ||
          (hasGrid &&
              floor.layoutCells.contains(LayoutCellType.assemblyPoint));
      if (!hasAssemblyPoint) {
        issues.add(
          EvacuationAnalysisIssue(
            title: 'Assembly point is not mapped',
            details:
                'Add a designated assembly point and verify it is outside the hazard area.',
            severity: EvacuationIssueSeverity.warning,
            floorName: floor.name,
          ),
        );
      }
      final hasExtinguisher = floor.markers.any(
            (marker) => marker.category == SafetyCategory.extinguisher,
          ) ||
          (hasGrid &&
              floor.layoutCells.contains(LayoutCellType.extinguisher));
      if (!hasExtinguisher) {
        issues.add(
          EvacuationAnalysisIssue(
            title: 'Fire extinguisher is not mapped',
            details:
                'Record the location of appropriate fire equipment on this floor.',
            severity: EvacuationIssueSeverity.warning,
            floorName: floor.name,
          ),
        );
      }

      if (floorRoutes.isEmpty) {
        issues.add(
          EvacuationAnalysisIssue(
            title: 'No evacuation route is saved for this floor',
            details:
                'Create at least one route from an occupied area to a mapped exit.',
            severity: EvacuationIssueSeverity.warning,
            floorName: floor.name,
          ),
        );
        continue;
      }

      if (!hasGrid) continue;
      for (final route in floorRoutes) {
        final exit = route.findExitOnFloor(floor);
        if (exit == null ||
            exit.row == null ||
            exit.col == null ||
            route.startRow == null ||
            route.startCol == null) {
          issues.add(
            EvacuationAnalysisIssue(
              title: 'Route endpoints need location details',
              details:
                  'Map the route start and selected exit on the floor plan.',
              severity: EvacuationIssueSeverity.critical,
              floorName: floor.name,
            ),
          );
        } else if (route.findPathOnFloor(floor) == null) {
          issues.add(
            EvacuationAnalysisIssue(
              title: 'Possible obstruction on a saved route',
              details:
                  '"${route.fromLocation}" cannot reach "${route.exitLabel}" '
                  'through the current map. Check walls and corridor connections.',
              severity: EvacuationIssueSeverity.critical,
              floorName: floor.name,
            ),
          );
        }
      }
    }

    if (mappedExitCount != building.exitCount) {
      issues.add(
        EvacuationAnalysisIssue(
          title: 'Building exit total does not match mapped exits',
          details:
              'The profile lists ${building.exitCount} exits, while the floor maps '
              'contain $mappedExitCount positioned exits.',
          severity: EvacuationIssueSeverity.warning,
        ),
      );
    }
    if (building.emergencyPlans.isEmpty) {
      issues.add(
        const EvacuationAnalysisIssue(
          title: 'No emergency scenario plans are saved',
          details:
              'Create plans for relevant emergencies and assign verified routes.',
          severity: EvacuationIssueSeverity.warning,
        ),
      );
    }

    return List.unmodifiable(issues);
  }
}
