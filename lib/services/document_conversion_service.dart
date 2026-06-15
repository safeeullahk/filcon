// lib/services/document_conversion_service.dart
//
// Fully offline. No API calls. No paid licenses.
// DOCX is a ZIP of XML files — we read/write it with the `archive` package.
// PDF is read with syncfusion_flutter_pdf and written with the `pdf` package.

import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'dart:convert';
import '../config/app_config.dart';
import '../models/converted_file.dart';
import 'base_converter.dart';

class DocumentConversionService extends BaseConverter {
  @override
  String get converterName => 'DocumentConversionService';

  @override
  List<String> get supportedInputFormats => AppConfig.documentFormats;

  @override
  List<String> outputFormatsFor(String inputExtension) =>
      AppConfig.documentOutputFormats[inputExtension.toLowerCase()] ?? [];

  // ── Router ─────────────────────────────────────────────────────────────────
  @override
  Future<ConversionResult> convert({
    required SelectedFile file,
    required String targetFormat,
    required String outputDir,
    void Function(double progress)? onProgress,
  }) async {
    try {
      onProgress?.call(0.05);
      final target = targetFormat.toLowerCase();

      switch (target) {
        case 'pdf':
          return await _anyToPdf(file, outputDir, onProgress);
        case 'docx':
          return await _anyToDocx(file, outputDir, onProgress);
        case 'txt':
          return await _anyToTxt(file, outputDir, onProgress);
        default:
          return _fail(file, targetFormat, 'Conversion to .$targetFormat is not supported yet.');
      }
    } catch (e) {
      return _fail(file, targetFormat, 'Conversion error: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // → PDF
  // ══════════════════════════════════════════════════════════════════════════

  Future<ConversionResult> _anyToPdf(
    SelectedFile file,
    String outputDir,
    void Function(double)? onProgress,
  ) async {
    onProgress?.call(0.15);
    final text = await _extractText(file);
    onProgress?.call(0.55);

    final outputPath = p.join(outputDir, '${p.basenameWithoutExtension(file.name)}_filcon.pdf');
    await _textToPdfFile(text, outputPath);

    onProgress?.call(1.0);
    return ConversionResult(
      source: file,
      outputPath: outputPath,
      outputFormat: 'pdf',
      success: true,
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // → DOCX  (built from scratch as a ZIP/XML — fully offline, zero licenses)
  // ══════════════════════════════════════════════════════════════════════════

  Future<ConversionResult> _anyToDocx(
    SelectedFile file,
    String outputDir,
    void Function(double)? onProgress,
  ) async {
    onProgress?.call(0.15);
    final text = await _extractText(file);
    onProgress?.call(0.55);

    final outputPath = p.join(outputDir, '${p.basenameWithoutExtension(file.name)}_filcon.docx');
    await _buildDocx(text, outputPath);

    onProgress?.call(1.0);
    return ConversionResult(
      source: file,
      outputPath: outputPath,
      outputFormat: 'docx',
      success: true,
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // → TXT
  // ══════════════════════════════════════════════════════════════════════════

  Future<ConversionResult> _anyToTxt(
    SelectedFile file,
    String outputDir,
    void Function(double)? onProgress,
  ) async {
    onProgress?.call(0.2);
    final text = await _extractText(file);
    onProgress?.call(0.8);

    final outputPath = p.join(outputDir, '${p.basenameWithoutExtension(file.name)}_filcon.txt');
    await File(outputPath).writeAsString(text);

    onProgress?.call(1.0);
    return ConversionResult(
      source: file,
      outputPath: outputPath,
      outputFormat: 'txt',
      success: true,
    );
  }

  Future<List<int>> _readFileBytes(SelectedFile file) async {
    if (file.bytes != null) return file.bytes!;

    if (file.path != null && file.path!.isNotEmpty) {
      return await File(file.path!).readAsBytes();
    }

    throw Exception('File has no accessible data (bytes/path null)');
  }
  // ══════════════════════════════════════════════════════════════════════════
  // TEXT EXTRACTION (shared by all converters above)
  // ══════════════════════════════════════════════════════════════════════════

  Future<String> _extractText(SelectedFile file) async {
    final ext = file.extension.toLowerCase();
    switch (ext) {
      case 'txt':
        if (file.bytes != null) {
          return utf8.decode(file.bytes!);
        }
        return await File(file.path!).readAsString();

      case 'pdf':
        final bytes = await _readFileBytes(file);
        return _extractTextFromPdf(bytes);
      case 'docx':
      case 'doc':
        final bytes = await _readFileBytes(file);
        return _extractTextFromDocx(bytes);
      case 'rtf':
        String raw;
        if (file.bytes != null) {
          raw = utf8.decode(file.bytes!);
        } else {
          raw = await File(file.path!).readAsString();
        }
        return _stripRtf(raw);

      case 'odt':
        final bytes = await _readFileBytes(file);
        return _extractTextFromOdt(bytes);
      default:
        return '[Cannot extract text from .$ext files.]';
    }
  }

  // ── PDF text extraction via Syncfusion ─────────────────────────────────────
  String _extractTextFromPdf(List<int> bytes) {
    try {
      final sfDoc = sf.PdfDocument(inputBytes: bytes);
      final extractor = sf.PdfTextExtractor(sfDoc);
      final text = extractor.extractText();
      sfDoc.dispose();
      return text.isEmpty ? '[No extractable text found in PDF.]' : text;
    } catch (e) {
      return '[PDF text extraction failed: $e]';
    }
  }

  // ── DOCX text extraction via archive (ZIP → XML) ───────────────────────────
  // DOCX = ZIP containing word/document.xml
  // We unzip in memory and parse <w:t> tags — no external docx package needed.
  String _extractTextFromDocx(List<int> bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(Uint8List.fromList(bytes));

      ArchiveFile? docXml;
      for (final file in archive) {
        if (file.name == 'word/document.xml') {
          docXml = file;
          break;
        }
      }

      if (docXml == null) {
        return '[Could not find document.xml inside DOCX.]';
      }

      // Properly decompress the archive entry
      final rawBytes =
          docXml.content is Uint8List ? docXml.content as Uint8List : Uint8List.fromList(docXml.content as List<int>);

      String xmlContent = utf8.decode(rawBytes, allowMalformed: true);

      // ── Step 1: Replace paragraph/line-break tags with newlines FIRST ──────
      xmlContent = xmlContent
          .replaceAll(RegExp(r'<w:p[ >][^>]*>'), '\n') // paragraph start = newline
          .replaceAll('</w:p>', '')
          .replaceAll('<w:br/>', '\n')
          .replaceAll('<w:br />', '\n');

      // ── Step 2: Extract only <w:t> content ──────────────────────────────────
      final runRegex = RegExp(r'<w:t[^>]*>(.*?)<\/w:t>', dotAll: true);
      final matches = runRegex.allMatches(xmlContent);

      if (matches.isNotEmpty) {
        // Rebuild with newlines preserved from step 1
        // Replace <w:t>text</w:t> with just text, keep \n markers
        String result = xmlContent;
        // Remove all remaining XML tags
        result = result.replaceAll(RegExp(r'<[^>]+>'), '');
        // Decode XML entities
        result = result
            .replaceAll('&amp;', '&')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .replaceAll('&quot;', '"')
            .replaceAll('&apos;', "'")
            .replaceAll('&#xA;', '\n')
            .replaceAll('&#x9;', '\t');
        // Clean up excessive blank lines
        result = result.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
        return result.isEmpty ? '[No text found in DOCX.]' : result;
      }

      // ── Step 3: Nuclear fallback — strip ALL tags ───────────────────────────
      String fallback = xmlContent
          .replaceAll(RegExp(r'<[^>]+>'), ' ')
          .replaceAll('&amp;', '&')
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll(RegExp(r' {2,}'), ' ')
          .trim();

      return fallback.isEmpty ? '[No text found in DOCX.]' : fallback;
    } catch (e) {
      return '[DOCX extraction failed: $e]';
    }
  }

  // ── ODT text extraction via archive (ZIP → XML) ───────────────────────────
  // ODT = ZIP containing content.xml
  String _extractTextFromOdt(List<int> bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      ArchiveFile? contentXml;
      for (final file in archive) {
        if (file.name == 'content.xml') {
          contentXml = file;
          break;
        }
      }
      if (contentXml == null) return '[Could not find content.xml in ODT.]';

      final xml = String.fromCharCodes(contentXml.content as List<int>);
      // Strip all XML tags, decode basic entities
      String text = xml.replaceAll(RegExp(r'<[^>]+>'), ' ');
      text = text
          .replaceAll('&amp;', '&')
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&quot;', '"')
          .replaceAll('&apos;', "'")
          .replaceAll(RegExp(r' {2,}'), ' ')
          .trim();
      return text.isEmpty ? '[No text found in ODT.]' : text;
    } catch (e) {
      return '[ODT extraction failed: $e]';
    }
  }

  // ── RTF stripping ──────────────────────────────────────────────────────────
  String _stripRtf(String raw) {
    String text = raw;
    // Remove RTF control words and groups
    text = text.replaceAll(RegExp(r'\\[a-z]+\-?[0-9]* ?'), ' ');
    text = text.replaceAll(RegExp(r'[{}\\]'), '');
    text = text.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    return text.isEmpty ? '[No text found in RTF.]' : text;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BUILD PDF FILE from plain text
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> _textToPdfFile(String text, String outputPath) async {
    final doc = pw.Document();
    final lines = text.split('\n');
    const linesPerPage = 48;

    final pages = <List<String>>[];
    for (var i = 0; i < lines.length; i += linesPerPage) {
      final end = (i + linesPerPage).clamp(0, lines.length);
      pages.add(lines.sublist(i, end));
    }
    if (pages.isEmpty) pages.add(['(empty document)']);

    for (final pageLines in pages) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(52),
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: pageLines
                .map((line) => pw.Text(
                      line.isEmpty ? ' ' : line,
                      style: const pw.TextStyle(fontSize: 11),
                    ))
                .toList(),
          ),
        ),
      );
    }

    await File(outputPath).writeAsBytes(await doc.save());
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BUILD DOCX FILE from plain text  (ZIP + XML — fully offline)
  //
  // A minimal valid DOCX needs these files inside the ZIP:
  //   [Content_Types].xml
  //   _rels/.rels
  //   word/document.xml
  //   word/_rels/document.xml.rels
  //   word/styles.xml          (optional but prevents Word warnings)
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> _buildDocx(String text, String outputPath) async {
    final archive = Archive();

    // ── [Content_Types].xml ─────────────────────────────────────────────────
    archive.addFile(_archiveFile(
      '[Content_Types].xml',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml"
    ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml"
    ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>''',
    ));

    // ── _rels/.rels ──────────────────────────────────────────────────────────
    archive.addFile(_archiveFile(
      '_rels/.rels',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1"
    Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument"
    Target="word/document.xml"/>
</Relationships>''',
    ));

    // ── word/_rels/document.xml.rels ─────────────────────────────────────────
    archive.addFile(_archiveFile(
      'word/_rels/document.xml.rels',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1"
    Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles"
    Target="styles.xml"/>
</Relationships>''',
    ));

    // ── word/styles.xml ──────────────────────────────────────────────────────
    archive.addFile(_archiveFile(
      'word/styles.xml',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal">
    <w:name w:val="Normal"/>
    <w:rPr>
      <w:sz w:val="24"/>
      <w:szCs w:val="24"/>
    </w:rPr>
  </w:style>
</w:styles>''',
    ));

    // ── word/document.xml ────────────────────────────────────────────────────
    final paragraphsXml = _buildParagraphsXml(text);
    archive.addFile(_archiveFile(
      'word/document.xml',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
$paragraphsXml
    <w:sectPr>
      <w:pgSz w:w="11906" w:h="16838"/>
      <w:pgMar w:top="1417" w:right="1417" w:bottom="1417" w:left="1417"/>
    </w:sectPr>
  </w:body>
</w:document>''',
    ));

    // ── Write ZIP to disk ────────────────────────────────────────────────────
    final zipBytes = ZipEncoder().encode(archive);
    if (zipBytes == null) throw Exception('Failed to encode DOCX ZIP.');
    await File(outputPath).writeAsBytes(Uint8List.fromList(zipBytes));
  }

  /// Converts plain text lines into <w:p> XML paragraphs.
  String _buildParagraphsXml(String text) {
    final lines = text.split('\n');
    final buffer = StringBuffer();

    for (final line in lines) {
      final escaped = _escapeXml(line);
      if (escaped.trim().isEmpty) {
        // Blank paragraph for empty lines
        buffer.writeln('    <w:p><w:pPr/></w:p>');
      } else {
        buffer.writeln('''    <w:p>
      <w:r>
        <w:rPr><w:sz w:val="24"/></w:rPr>
        <w:t xml:space="preserve">$escaped</w:t>
      </w:r>
    </w:p>''');
      }
    }
    return buffer.toString();
  }

  /// Escapes special XML characters in text content.
  String _escapeXml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  /// Creates an ArchiveFile from a string content.
  ArchiveFile _archiveFile(String name, String content) {
    final bytes = Uint8List.fromList(content.codeUnits);
    return ArchiveFile(name, bytes.length, bytes);
  }

  /// Helper to return a failed ConversionResult.
  ConversionResult _fail(SelectedFile file, String format, String message) {
    return ConversionResult(
      source: file,
      outputPath: '',
      outputFormat: format,
      success: false,
      errorMessage: message,
    );
  }
}
