import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/building_profile.dart';

class PdfReportService {
  Future<Uint8List> buildReport(BuildingProfile building) async {
    final document = pw.Document();
    final floors = List<FloorPlan>.from(building.resolvedFloors)
      ..sort((a, b) => a.levelNumber.compareTo(b.levelNumber));

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Evacuation Safety Report',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Text(
            building.name,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text('${building.type} - ${building.address}'),
          pw.Text(
            '${building.maxOccupancy} maximum occupants | '
            '${building.exitCount} exits | ${building.routeCount} routes | '
            '${building.equipmentCount} safety items',
          ),
          pw.SizedBox(height: 18),
          pw.Header(level: 1, text: 'Floor-by-floor safety overview'),
          ...floors.map((floor) => _buildFloorSection(building, floor)),
          pw.Header(level: 1, text: 'Emergency scenario plans'),
          if (building.emergencyPlans.isEmpty)
            pw.Text('No emergency scenario plans have been saved.')
          else
            ...building.emergencyPlans.map(
              (plan) => _buildEmergencyPlanSection(building, plan),
            ),
        ],
      ),
    );
    return document.save();
  }

  Future<void> exportBuildingReport(BuildingProfile building) async {
    final safeName = building.name
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final filename =
        '${safeName.isEmpty ? 'building' : safeName}_evacuation_report.pdf';
    await Printing.sharePdf(
      bytes: await buildReport(building),
      filename: filename,
    );
  }

  pw.Widget _buildFloorSection(BuildingProfile building, FloorPlan floor) {
    final markers = floor.resolvedMarkers;
    final exits = markers
        .where((marker) => marker.category == SafetyCategory.exit)
        .toList();
    final equipment = markers
        .where((marker) => marker.category != SafetyCategory.exit)
        .toList();
    final routes = building.evacuationRoutes
        .where((route) => route.floorId == floor.id)
        .toList();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Header(level: 2, text: '${floor.badgeLabel} - ${floor.name}'),
        pw.Text(
          '${exits.length} emergency exits | ${equipment.length} safety items',
        ),
        if (floor.layoutCells.length == floor.layoutCols * floor.layoutRows &&
            floor.layoutCols > 0 &&
            floor.layoutRows > 0) ...[
          pw.SizedBox(height: 8),
          _buildLayoutGrid(floor),
          pw.SizedBox(height: 8),
          pw.Text(
            'Map legend: ${LayoutCellType.room.label}, '
            '${LayoutCellType.corridor.label}, ${LayoutCellType.stairs.label}, '
            '${LayoutCellType.exit.label}, ${LayoutCellType.assemblyPoint.label}.',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ] else
          pw.Text('No manual floor layout is available for this floor.'),
        pw.SizedBox(height: 6),
        pw.Text(
          'Emergency exits and safety equipment',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
        if (markers.isEmpty)
          pw.Text('No safety markers recorded.')
        else
          ...markers.map(
            (marker) => pw.Text(
              '${marker.category.label}: ${marker.label} - ${marker.location}',
            ),
          ),
        pw.SizedBox(height: 6),
        pw.Text(
          'Evacuation routes',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
        if (routes.isEmpty)
          pw.Text('No saved evacuation routes for this floor.')
        else
          ...routes.map((route) {
            final exit = route.findExitOnFloor(floor)?.label ?? route.exitLabel;
            final path = route.findPathOnFloor(floor);
            return pw.Text(
              '${route.fromLocation} -> $exit'
              '${path == null ? '' : ' (${path.length - 1} steps)'}',
            );
          }),
        pw.SizedBox(height: 12),
      ],
    );
  }

  pw.Widget _buildLayoutGrid(FloorPlan floor) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
      children: List.generate(
        floor.layoutRows,
        (row) => pw.TableRow(
          children: List.generate(floor.layoutCols, (col) {
            final cell = floor.layoutCells[row * floor.layoutCols + col];
            final label = switch (cell) {
              LayoutCellType.empty => '',
              LayoutCellType.wall => 'W',
              LayoutCellType.blocked => 'BLK',
              LayoutCellType.locked => 'LCK',
              LayoutCellType.hazard => 'HAZ',
              LayoutCellType.room => 'RM',
              LayoutCellType.corridor => 'CO',
              LayoutCellType.exit => 'EXIT',
              LayoutCellType.stairs => 'STA',
              LayoutCellType.extinguisher => 'EXT',
              LayoutCellType.firstAid => 'AID',
              LayoutCellType.fireAlarm => 'ALM',
              LayoutCellType.assemblyPoint => 'ASM',
            };
            return pw.Container(
              height: 22,
              alignment: pw.Alignment.center,
              color: _cellColor(cell),
              child: pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 7,
                  color: cell == LayoutCellType.empty
                      ? PdfColors.black
                      : PdfColors.white,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  PdfColor _cellColor(LayoutCellType cell) => switch (cell) {
    LayoutCellType.empty => PdfColors.white,
    LayoutCellType.wall => PdfColors.grey700,
    LayoutCellType.blocked => PdfColors.grey900,
    LayoutCellType.locked => PdfColors.red900,
    LayoutCellType.hazard => PdfColors.orange900,
    LayoutCellType.room => PdfColors.blue700,
    LayoutCellType.corridor => PdfColors.blue300,
    LayoutCellType.exit => PdfColors.red,
    LayoutCellType.stairs => PdfColors.indigo,
    LayoutCellType.extinguisher => PdfColors.deepOrange,
    LayoutCellType.firstAid => PdfColors.green,
    LayoutCellType.fireAlarm => PdfColors.orange,
    LayoutCellType.assemblyPoint => PdfColors.teal,
  };

  pw.Widget _buildEmergencyPlanSection(
    BuildingProfile building,
    EmergencyEvacuationPlan plan,
  ) {
    final routes = building.evacuationRoutes
        .where((route) => plan.routeIds.contains(route.id))
        .toList();
    final lines = <String>[];
    for (final route in routes) {
      final floor = building.resolvedFloors
          .where((item) => item.id == route.floorId)
          .firstOrNull;
      if (floor == null) continue;
      final exit = route.findExitOnFloor(floor)?.label ?? route.exitLabel;
      final alternativeExits = floor.detectedExits
          .where((marker) => marker.id != route.exitMarkerId)
          .map((marker) => marker.label)
          .toList();
      final assemblyPoints = floor.resolvedMarkers
          .where((marker) => marker.category == SafetyCategory.assemblyPoint)
          .map((marker) => marker.label)
          .toSet()
          .toList();
      lines.add(
        '${floor.badgeLabel} ${floor.name}: ${route.fromLocation} -> $exit. '
        'Alternative exits: ${alternativeExits.isEmpty ? 'None' : alternativeExits.join(', ')}. '
        'Assembly point: ${assemblyPoints.isEmpty ? 'Not designated' : assemblyPoints.join(', ')}.',
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Header(level: 2, text: '${plan.scenario.label} evacuation plan'),
        if (lines.isEmpty)
          pw.Text('No routes are currently linked to this plan.')
        else
          ...lines.map(pw.Text.new),
        ...plan.scenario.instructions.map(
          (instruction) => pw.Bullet(text: instruction),
        ),
        pw.SizedBox(height: 10),
      ],
    );
  }
}
