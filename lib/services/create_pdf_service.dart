// services/create_pdf_service.dart
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/pdf_document_model.dart';

class PdfService {
  Future<String> generatePdf(
    PdfDocumentModel document, {
    List<dynamic>? quillDelta,
  }) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return [
            // Title
            if (document.title.isNotEmpty)
              pw.Text(
                document.title,
                style: pw.TextStyle(
                  fontSize: 28,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),

            if (document.title.isNotEmpty) pw.SizedBox(height: 20),

            // Date
            pw.Text(
              'Created: ${DateFormat('MMMM dd, yyyy').format(document.createdAt)}',
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 20),
            // Divider
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 20),
            // Content
            ..._buildPdfFromDelta(quillDelta),
          ];
        },
      ),
    );

    final tempDir = await getTemporaryDirectory();

    final fileName =
        '${document.title.isNotEmpty ? document.title : 'document'}_${DateTime.now().millisecondsSinceEpoch}.pdf';

    final file = File('${tempDir.path}/$fileName');

    await file.writeAsBytes(await pdf.save());

// Modern SharePlus API (no deprecation)
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: document.title.isNotEmpty ? document.title : 'FilCon Document',
      ),
    );
    return file.path;
  }

  List<pw.Widget> _buildPdfFromDelta(List<dynamic>? delta) {
    if (delta == null || delta.isEmpty) {
      return [pw.Text("No content")];
    }

    final widgets = <pw.Widget>[];

    for (final op in delta) {
      final insert = op['insert'];

      if (insert is String) {
        final attributes = op['attributes'] ?? {};
        widgets.add(
          pw.Paragraph(
            text: insert,
            style: pw.TextStyle(
              fontSize: _parseFontSize(attributes['size']),
              fontWeight: attributes['bold'] == true ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontStyle: attributes['italic'] == true ? pw.FontStyle.italic : pw.FontStyle.normal,
              decoration: attributes['underline'] == true ? pw.TextDecoration.underline : pw.TextDecoration.none,
            ),
          ),
        );
      }
    }

    return widgets;
  }

  double _parseFontSize(dynamic size) {
    if (size == null) return 14;

    if (size is num) {
      return size.toDouble();
    }

    switch (size.toString()) {
      case 'small':
        return 12;
      case 'large':
        return 18;
      case 'huge':
        return 24;
      default:
        return 14;
    }
  }
}
