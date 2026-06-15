// lib/widgets/selected_files_panel.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/converted_file.dart';
import '../viewmodels/conversion_viewmodel.dart';

class SelectedFilesPanel extends StatelessWidget {
  const SelectedFilesPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ConversionViewModel>();
    final files = vm.selectedFiles;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.folder_open_rounded,
                color: theme.colorScheme.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              '${files.length} file${files.length == 1 ? '' : 's'} selected',
              style: theme.textTheme.titleMedium,
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => vm.pickFiles(),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add more'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: files.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            return _FileListTile(file: files[index])
                .animate()
                .fadeIn(delay: (index * 60).ms, duration: 300.ms)
                .slideY(begin: 0.1, end: 0, duration: 300.ms);
          },
        ),
      ],
    );
  }
}

class _FileListTile extends StatelessWidget {
  final SelectedFile file;
  const _FileListTile({required this.file});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final vm = context.read<ConversionViewModel>();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dividerColor,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _extColor(file.extension, colorScheme).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                file.extension.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: _extColor(file.extension, colorScheme),
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  style: theme.textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Text(
                  file.displaySize,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded,
                size: 18, color: theme.colorScheme.error),
            onPressed: () => vm.removeFile(file),
            tooltip: 'Remove',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Color _extColor(String ext, ColorScheme cs) {
    switch (ext.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return const Color(0xFFFF7043);
      case 'png':
        return const Color(0xFF42A5F5);
      case 'webp':
        return const Color(0xFF26C6DA);
      case 'gif':
        return const Color(0xFFAB47BC);
      case 'pdf':
        return const Color(0xFFEF5350);
      case 'docx':
      case 'doc':
        return const Color(0xFF1565C0);
      case 'txt':
        return const Color(0xFF78909C);
      default:
        return cs.primary;
    }
  }
}
