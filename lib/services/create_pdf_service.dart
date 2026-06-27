// services/create_pdf_service.dart
import 'package:flutter_quill/quill_delta.dart';
import 'package:flutter_quill_to_pdf/flutter_quill_to_pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart';
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import '../models/pdf_document_model.dart';

class PdfService {
  Future<String> generatePdf(
    PdfDocumentModel document, {
    List<dynamic>? quillDelta,
  }) async {
    if (quillDelta == null || quillDelta.isEmpty) {
      throw Exception("Document is empty");
    }
    final tempDir = await getTemporaryDirectory();

    final fileName =
        '${document.title.isNotEmpty ? document.title : 'document'}_${DateTime.now().millisecondsSinceEpoch}.pdf';

    final file = File('${tempDir.path}/$fileName');

    PDFConverter pdfConverter =
        PDFConverter(document: Delta.fromJson(quillDelta), pageFormat: PDFPageFormat.a4, fallbacks: [Font.courier()]);

    final pdfDocument = await pdfConverter.createDocument();

    if (pdfDocument == null) {
      throw Exception('Failed to generate PDF');
    }

    await file.writeAsBytes(await pdfDocument.save());
// Modern SharePlus API (no deprecation)
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: document.title.isNotEmpty ? document.title : 'FilCon Document',
      ),
    );
    return file.path;
  }
}
