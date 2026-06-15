// lib/widgets/results_panel.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import '../models/converted_file.dart';
import '../viewmodels/conversion_viewmodel.dart';

class ResultsPanel extends StatelessWidget {
  const ResultsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ConversionViewModel>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final succeeded = vm.successResults;
    final failed = vm.failedResults;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ─────────────────────────────────────────────────────────
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: succeeded.isNotEmpty
                    ? const Color(0xFF66BB6A).withOpacity(0.15)
                    : colorScheme.error.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                succeeded.isNotEmpty ? Icons.check_circle_rounded : Icons.error_rounded,
                color: succeeded.isNotEmpty ? const Color(0xFF66BB6A) : colorScheme.error,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                succeeded.isNotEmpty
                    ? '${succeeded.length} file${succeeded.length == 1 ? '' : 's'} converted!'
                    : 'Conversion failed',
                style: theme.textTheme.headlineSmall,
              ),
            ),
          ],
        ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1),

        if (succeeded.isNotEmpty) ...[
          const SizedBox(height: 16),
          // Share All button
          if (succeeded.length > 1)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => vm.shareAll(),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text('Share All (${succeeded.length})'),
              ),
            ).animate().fadeIn(delay: 100.ms, duration: 300.ms),

          const SizedBox(height: 12),

          // Individual result tiles
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: succeeded.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) => _ResultTile(result: succeeded[i], index: i),
          ),
        ],

        // ── Failed results ─────────────────────────────────────────────────
        if (failed.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Failed conversions', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ...failed.map((r) => _FailedTile(result: r)),
        ],

        const SizedBox(height: 20),

        // Convert again button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => vm.reset(),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Convert more files'),
          ),
        ).animate().fadeIn(delay: 300.ms, duration: 300.ms),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  final ConversionResult result;
  final int index;
  const _ResultTile({required this.result, required this.index});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final vm = context.read<ConversionViewModel>();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF66BB6A).withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF66BB6A).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                result.outputFormat.toUpperCase(),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.primary,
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
                  result.outputFileName,
                  style: theme.textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                Text('Saved to FilCon folder', style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          // Open button
          IconButton(
            icon: Icon(Icons.open_in_new_rounded, size: 18, color: colorScheme.primary),
            tooltip: 'Open file',
            onPressed: () => OpenFilex.open(result.outputPath),
            visualDensity: VisualDensity.compact,
          ),
          // Share button
          IconButton(
            icon: Icon(Icons.share_rounded, size: 18, color: colorScheme.primary),
            tooltip: 'Share',
            onPressed: () => vm.shareFile(result),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    ).animate().fadeIn(delay: (100 + index * 80).ms, duration: 350.ms).slideY(begin: 0.1, end: 0);
  }
}

class _FailedTile extends StatelessWidget {
  final ConversionResult result;
  const _FailedTile({required this.result});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.error.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.error.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: colorScheme.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(result.source.name, style: theme.textTheme.titleMedium),
                Text(
                  result.errorMessage ?? 'Unknown error',
                  style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.error),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
