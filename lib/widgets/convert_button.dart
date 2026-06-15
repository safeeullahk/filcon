// lib/widgets/convert_button.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../viewmodels/conversion_viewmodel.dart';

class ConvertButton extends StatelessWidget {
  const ConvertButton({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ConversionViewModel>();
    final canConvert = vm.canConvert && !vm.isConverting;

    return AnimatedOpacity(
      opacity: canConvert ? 1.0 : 0.45,
      duration: const Duration(milliseconds: 250),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: canConvert ? () => vm.startConversion() : null,
          icon: const Icon(Icons.bolt_rounded, size: 20),
          label: Text(
            vm.targetFormat != null
                ? 'Convert to .${vm.targetFormat!.toUpperCase()}'
                : 'Select a format first',
          ),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 18),
          ),
        ),
      ),
    )
        .animate(target: canConvert ? 1 : 0)
        .scaleXY(begin: 0.97, end: 1.0, duration: 200.ms);
  }
}
