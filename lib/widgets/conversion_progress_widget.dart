// lib/widgets/conversion_progress_widget.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../viewmodels/conversion_viewmodel.dart';

class ConversionProgressWidget extends StatelessWidget {
  const ConversionProgressWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ConversionViewModel>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pct = (vm.progress * 100).toInt();

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: colorScheme.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.primary.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          // Animated icon
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colorScheme.primary.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.autorenew_rounded,
              color: colorScheme.primary,
              size: 30,
            ),
          )
              .animate(onPlay: (c) => c.repeat())
              .rotate(duration: 1200.ms, curve: Curves.linear),

          const SizedBox(height: 20),

          Text(
            'Converting…',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$pct% complete',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: vm.progress,
              minHeight: 10,
              backgroundColor: colorScheme.primary.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
            ),
          ),

          const SizedBox(height: 12),
          Text(
            '${vm.selectedFiles.length} file${vm.selectedFiles.length == 1 ? '' : 's'} • to .${vm.targetFormat?.toUpperCase()}',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).scaleXY(begin: 0.95, end: 1.0);
  }
}
