// viewmodels/pdf_creator_viewmodel.dart
import 'package:flutter/material.dart';
import '../models/pdf_document_model.dart';
import '../services/create_pdf_service.dart';

class PdfCreatorViewModel extends ChangeNotifier {
  final PdfService _pdfService;

  late PdfDocumentModel _document;
  bool _isGenerating = false;
  String? _errorMessage;
  String? _successMessage;

  PdfCreatorViewModel({required PdfService pdfService}) : _pdfService = pdfService {
    _initializeDocument();
  }

  // Getters
  PdfDocumentModel get document => _document;
  bool get isGenerating => _isGenerating;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  int get characterCount => _document.characterCount;
  List<dynamic>? quillDelta;
  void setQuillData(List<dynamic> data) {
    quillDelta = data;
    notifyListeners();
  }

  void _initializeDocument() {
    _document = PdfDocumentModel(
      title: '',
      content: '',
      isBold: false,
      isItalic: false,
      isUnderline: false,
      fontSize: 12,
      textColor: Colors.black,
      textAlign: TextAlign.left,
      createdAt: DateTime.now(),
    );
  }

  // Update Methods
  void updateTitle(String title) {
    _document = _document.copyWith(title: title);
    _clearMessages();
    notifyListeners();
  }

  void updateContent(String content) {
    _document = _document.copyWith(content: content);
    _clearMessages();
    notifyListeners();
  }

  void toggleBold() {
    _document = _document.copyWith(isBold: !_document.isBold);
    notifyListeners();
  }

  void toggleItalic() {
    _document = _document.copyWith(isItalic: !_document.isItalic);
    notifyListeners();
  }

  void toggleUnderline() {
    _document = _document.copyWith(isUnderline: !_document.isUnderline);
    notifyListeners();
  }

  void updateFontSize(double size) {
    _document = _document.copyWith(fontSize: size);
    notifyListeners();
  }

  void updateTextColor(Color color) {
    _document = _document.copyWith(textColor: color);
    notifyListeners();
  }

  void updateTextAlign(TextAlign align) {
    _document = _document.copyWith(textAlign: align);
    notifyListeners();
  }

  // PDF Generation
  Future<void> generatePdf() async {
    if (_document.content.isEmpty) {
      _errorMessage = 'Please add some content to your document';
      notifyListeners();
      return;
    }

    try {
      _isGenerating = true;
      _clearMessages();
      notifyListeners();

      final filePath = await _pdfService.generatePdf(
        _document,
        quillDelta: quillDelta,
      );
      _successMessage = 'PDF saved successfully to:\n$filePath';
      _document = _document.copyWith(createdAt: DateTime.now());
      print('PDF saved successfully to:\n$filePath');
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error generating PDF: $e';
      print(e);
      notifyListeners();
    } finally {
      _isGenerating = false;
      notifyListeners();
    }
  }

  void clearDocument() {
    _initializeDocument();
    _clearMessages();
    notifyListeners();
  }

  void _clearMessages() {
    _errorMessage = null;
    _successMessage = null;
  }

  void clearSuccessMessage() {
    _successMessage = null;
    notifyListeners();
  }

  void clearErrorMessage() {
    _errorMessage = null;
    notifyListeners();
  }

  void showSnackBar(BuildContext context, String message, bool isSuccess) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.error,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
