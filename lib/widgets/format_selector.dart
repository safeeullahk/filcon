// lib/widgets/format_selector.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../viewmodels/conversion_viewmodel.dart';

class FormatSelector extends StatelessWidget {
  const FormatSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ConversionViewModel>();
    final formats = vm.availableOutputFormats;
    final selected = vm.targetFormat;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (formats.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.transform_rounded,
                color: colorScheme.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              'Convert to',
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: List.generate(formats.length, (index) {
            final fmt = formats[index];
            final isSelected = fmt == selected;
            return _FormatChip(
              label: fmt.toUpperCase(),
              isSelected: isSelected,
              delay: index * 60,
              onTap: () => vm.selectOutputFormat(fmt),
            );
          }),
        ),
      ],
    );
  }
}

class _FormatChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final int delay;
  final VoidCallback onTap;

  const _FormatChip({
    required this.label,
    required this.isSelected,
    required this.delay,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primary
              : colorScheme.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? colorScheme.primary
                : colorScheme.primary.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: isSelected ? Colors.white : colorScheme.primary,
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(delay: delay.ms, duration: 250.ms)
        .scaleXY(begin: 0.88, end: 1.0, duration: 250.ms);
  }
}
