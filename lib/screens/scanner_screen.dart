// ============================================================================
//  views/scanner_screen.dart
//  Root screen — owns the ViewModel lifecycle and routes between steps.
//
//  This is the ONLY file that:
//    • Creates the ScannerViewModel
//    • Listens to it via ListenableBuilder
//    • Swaps between CropScreen / FilterScreen / DoneScreen
//    • Handles OS back button via PopScope
//
//  No business logic lives here — it's purely a coordinator.
// ============================================================================

import 'package:filcon/screens/crop_screen.dart';
import 'package:filcon/screens/done_screen.dart';
import 'package:filcon/screens/filter_screen.dart';
import 'package:filcon/widgets/error.dart';
import 'package:filcon/widgets/loading_overlay.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../viewmodels/scanner_viewmodel.dart';

class ScannerScreen extends StatefulWidget {
  /// Raw image path from camera / file picker — may be a content:// URI.
  /// ViewModel resolves it to a real file path on init.
  final String imagePath;

  const ScannerScreen({super.key, required this.imagePath});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late final ScannerViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = ScannerViewModel(rawImagePath: widget.imagePath);
    // Kick off path resolution + edge detection
    _vm.init();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  // ── OS back button handler ───────────────────────────────────────────────
  Future<bool> _onPopInvoked() async {
    // Let VM handle back navigation between steps first
    final handled = _vm.goBack();
    return !handled; // return true = pop the route; false = VM handled it
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _onPopInvoked();
        if (shouldPop && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) {
            return Stack(
              children: [
                // ── Step content ─────────────────────────────────────────────
                _buildStep(),

                // ── Loading overlay (shown above everything while processing)
                if (_vm.loading) const LoadingOverlay(),

                // ── Error banner (shown at bottom if an error occurred)
                if (_vm.error != null) ErrorBanner(message: _vm.error!),
              ],
            );
          },
        ),
      ),
    );
  }

  // ── Step router ──────────────────────────────────────────────────────────
  Widget _buildStep() {
    switch (_vm.step) {
      case ScanStep.crop:
        return CropScreen(vm: _vm);

      case ScanStep.filter:
        return FilterScreen(vm: _vm);

      case ScanStep.done:
        return DoneScreen(
          vm: _vm,
          onShare: _handleShare,
        );
    }
  }

  // ── Action handlers (keep UI concerns here, not in VM) ───────────────────

  void _handleShare() async {
    // TODO: integrate with share_plus plugin
    // Example: await Share.shareXFiles([XFile(_vm.finalPath!)]);
    if (_vm.finalPath == null) return;
    await SharePlus.instance.share(ShareParams(files: [XFile(_vm.finalPath!)]));
  }
}
