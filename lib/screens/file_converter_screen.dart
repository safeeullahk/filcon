// screens/file_converter_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../viewmodels/conversion_viewmodel.dart';
import '../viewmodels/theme_viewmodel.dart';
import '../viewmodels/navbar_viewmodel.dart';
import '../widgets/convert_button.dart';
import '../widgets/conversion_progress_widget.dart';
import '../widgets/error_banner.dart';
import '../widgets/file_picker_card.dart';
import '../widgets/format_selector.dart';
import '../widgets/results_panel.dart';
import '../widgets/selected_files_panel.dart';
import '../widgets/step_indicator.dart';

class FileConverterScreen extends StatelessWidget {
  const FileConverterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _Body();
  }
}

class _Body extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ConversionViewModel>();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StepIndicator().animate().fadeIn(duration: 400.ms).slideY(begin: -0.1),
          const SizedBox(height: 24),
          if (vm.errorMessage != null) ...[
            ErrorBanner(message: vm.errorMessage!),
            const SizedBox(height: 16),
          ],
          _StepContent(vm: vm),
        ],
      ),
    );
  }
}

class _StepContent extends StatelessWidget {
  final ConversionViewModel vm;
  const _StepContent({required this.vm});

  @override
  Widget build(BuildContext context) {
    if (vm.step == AppStep.converting) {
      return const ConversionProgressWidget();
    }

    if (vm.step == AppStep.done) {
      return const ResultsPanel();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: vm.hasSelectedFiles
              ? const SelectedFilesPanel(key: ValueKey('files'))
              : const FilePickerCard(key: ValueKey('picker')),
        ),
        if (vm.hasSelectedFiles) ...[
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 20),
          const FormatSelector().animate().fadeIn(duration: 350.ms).slideY(begin: 0.1),
          const SizedBox(height: 28),
          const ConvertButton(),
        ],
      ],
    );
  }
}
