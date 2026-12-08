import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Turns a captured picture of the monthly report into a one-page A4 PDF.
///
/// The report itself is drawn by Flutter and captured as an image on purpose:
/// a PDF text layer would need Arabic shaping and bidi, and the tools available
/// here do not shape Arabic. Rendering the page first keeps every Arabic letter
/// joined and in the right order, at print resolution.
Future<Uint8List> buildMonthlyReportPdf({
  required Uint8List imagePng,
  String footer = 'HealthyLife - progress report',
}) async {
  final document = pw.Document();
  final image = pw.MemoryImage(imagePng);

  document.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(24, 24, 24, 18),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: <pw.Widget>[
            pw.Expanded(child: pw.Image(image, fit: pw.BoxFit.contain)),
            pw.SizedBox(height: 8),
            pw.Text(
              footer,
              style: pw.TextStyle(
                fontSize: 13,
                color: PdfColor.fromInt(0xFF75819A),
              ),
            ),
          ],
        );
      },
    ),
  );

  return document.save();
}
