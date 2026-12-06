import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:ringbak/features/map/domain/campus_stop.dart';

/// Generates downloadable PDF operations reports for the Admin Dashboard.
abstract final class AdminPdfReportBuilder {
  static Future<Uint8List> buildReport({
    required String universityName,
    required String routeName,
    required List<CampusStop> stops,
    required DateTime generatedAt,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'RingBak — $universityName',
              style: const pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Text('Route: $routeName'),
            pw.Text('Generated: ${generatedAt.toIso8601String()}'),
            pw.SizedBox(height: 16),
            pw.Text(
              'Stops (${stops.length})',
              style: const pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['ID', 'Name (TR)', 'Name (EN)', 'Coordinates'],
              data: stops.map((s) {
                final coords = s.location == null
                    ? 'TODO(survey)'
                    : '${s.location!.lat.toStringAsFixed(5)},${s.location!.lng.toStringAsFixed(5)}';
                return [
                  s.id,
                  s.localizedName('tr'),
                  s.localizedName('en'),
                  coords,
                ];
              }).toList(),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }
}
