// lib/widgets/step_indicator.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/conversion_viewmodel.dart';

class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ConversionViewModel>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final steps = [
      _StepData(label: 'Select', icon: Icons.upload_file_rounded),
      _StepData(label: 'Format', icon: Icons.transform_rounded),
      _StepData(label: 'Convert', icon: Icons.bolt_rounded),
      _StepData(label: 'Done', icon: Icons.check_circle_rounded),
    ];

    final currentIndex = _stepIndex(vm.step);

    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          // Connector line
          final lineIndex = i ~/ 2;
          final isActive = lineIndex < currentIndex;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              height: 2,
              color: isActive
                  ? colorScheme.primary
                  : colorScheme.primary.withOpacity(0.15),
            ),
          );
        }

        final stepIndex = i ~/ 2;
        final step = steps[stepIndex];
        final isCompleted = stepIndex < currentIndex;
        final isCurrent = stepIndex == currentIndex;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isCompleted || isCurrent
                    ? colorScheme.primary
                    : colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
                boxShadow: isCurrent
                    ? [
                        BoxShadow(
                          color: colorScheme.primary.withOpacity(0.3),
                          blurRadius: 8,
                          spreadRadius: 1,
                        )
                      ]
                    : null,
              ),
              child: Icon(
                isCompleted ? Icons.check_rounded : step.icon,
                size: 16,
                color: isCompleted || isCurrent
                    ? Colors.white
                    : colorScheme.primary.withOpacity(0.4),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              step.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight:
                    isCurrent ? FontWeight.w700 : FontWeight.w400,
                color: isCurrent
                    ? colorScheme.primary
                    : theme.textTheme.bodyMedium?.color,
              ),
            ),
          ],
        );
      }),
    );
  }

  int _stepIndex(AppStep step) {
    switch (step) {
      case AppStep.idle:
        return 0;
      case AppStep.filesSelected:
        return 1;
      case AppStep.formatChosen:
        return 2;
      case AppStep.converting:
        return 2;
      case AppStep.done:
        return 3;
    }
  }
}

class _StepData {
  final String label;
  final IconData icon;
  const _StepData({required this.label, required this.icon});
}
