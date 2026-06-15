// screens/pdf_creator_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:provider/provider.dart';
import '../viewmodels/pdf_creator_viewmodel.dart';

class PdfCreatorScreen extends StatelessWidget {
  const PdfCreatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _Body();
  }
}

class _Body extends StatefulWidget {
  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  late TextEditingController _titleController;
  late FocusNode _contentFocusNode;
  late QuillController _controller;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _contentFocusNode = FocusNode();
    _controller = QuillController.basic();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PdfCreatorViewModel>(
      builder: (context, viewModel, _) {
        // Show messages - use a proper callback instead of WidgetsBinding
        if (viewModel.successMessage != null) {
          Future.microtask(() {
            if (mounted) {
              viewModel.clearSuccessMessage();
            }
          });
        }

        if (viewModel.errorMessage != null) {
          Future.microtask(() {
            if (mounted) {
              viewModel.showSnackBar(context, viewModel.errorMessage!, false);
              viewModel.clearErrorMessage();
            }
          });
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DocumentInfoSection(
                titleController: _titleController,
                viewModel: viewModel,
              ),
              const SizedBox(height: 24),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Theme.of(context).colorScheme.primary)),
                child: QuillSimpleToolbar(
                  controller: _controller,
                  config: const QuillSimpleToolbarConfig(
                    multiRowsDisplay: false,
                    showFontFamily: false,
                    showFontSize: false,
                    showSearchButton: false,
                    showListCheck: false,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                height: 400,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Theme.of(context).colorScheme.primary)),
                child: QuillEditor(
                  controller: _controller,
                  focusNode: _contentFocusNode,
                  scrollController: ScrollController(),
                  config: const QuillEditorConfig(placeholder: 'Start writing your document here...'),
                ),
              ),
              const SizedBox(height: 28),
              _ActionButtons(
                viewModel: viewModel,
                controller: _controller,
                onClear: () {
                  _showClearDialog(context, viewModel, _titleController);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showClearDialog(
    BuildContext context,
    PdfCreatorViewModel viewModel,
    TextEditingController titleController,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Document'),
        content: const Text('Are you sure you want to clear all content?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              viewModel.clearDocument();
              titleController.clear();
              _controller = QuillController.basic();
              setState(() {}); // force rebuild
              Navigator.pop(context);
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _DocumentInfoSection extends StatelessWidget {
  final TextEditingController titleController;
  final PdfCreatorViewModel viewModel;
  const _DocumentInfoSection({
    required this.titleController,
    required this.viewModel,
  });
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Document Details',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              controller: titleController,
              onChanged: (value) => viewModel.updateTitle(value),
              decoration: InputDecoration(
                hintText: 'Document Title (Optional)',
                hintStyle: TextStyle(color: Colors.grey[400]),
                border: InputBorder.none,
                prefixIcon: const Icon(Icons.title_rounded),
              ),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final PdfCreatorViewModel viewModel;
  final VoidCallback onClear;
  final QuillController controller;
  const _ActionButtons({
    required this.viewModel,
    required this.onClear,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: viewModel.isGenerating
              ? null
              : () {
                  final plainText = controller.document.toPlainText();
                  final quillJson = controller.document.toDelta().toJson();
                  viewModel.updateContent(plainText);
                  viewModel.setQuillData(quillJson);
                  viewModel.generatePdf();
                },
          icon: viewModel.isGenerating
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Icon(
                  Icons.save_alt_rounded,
                  color: Colors.white,
                ),
          label: Text(
            viewModel.isGenerating ? 'Generating...' : 'Generate & Share PDF',
            style: const TextStyle(fontSize: 16, color: Colors.white),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onClear,
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Clear Document'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
