// ============================================================================
//  views/crop/crop_screen.dart — pure view for the crop step
//  Reads: vm.edgeResult, vm.currentCorners, vm.imageSize, vm.loading
//  Calls: vm.updateCorners(), vm.confirmCrop(), vm.reDetectEdges()
// ============================================================================

import 'dart:io';
import 'package:filcon/widgets/crop_overlay.dart';
import 'package:filcon/widgets/primary_button.dart';
import 'package:flutter/material.dart';

import '../../viewmodels/scanner_viewmodel.dart';

class CropScreen extends StatelessWidget {
  final ScannerViewModel vm;
  const CropScreen({super.key, required this.vm});

  /// Fit image into container preserving aspect ratio
  Size _fitted(Size image, Size container) {
    final ia = image.width / image.height;
    final ca = container.width / container.height;
    return ia > ca ? Size(container.width, container.width / ia) : Size(container.height * ia, container.height);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Top bar ──────────────────────────────────────────────────────────
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Expanded(
                  child: Text(
                    'Adjust Crop',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: vm.loading ? null : vm.reDetectEdges,
                  child: const Text(
                    'Auto',
                    style: TextStyle(color: Color(0xFF00C2FF)),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Image + crop overlay ─────────────────────────────────────────────
        Expanded(
          child: vm.edgeResult == null
              ? const SizedBox.shrink()
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final display = _fitted(vm.imageSize, constraints.biggest);

                    return Center(
                      child: SizedBox(
                        width: display.width,
                        height: display.height,
                        child: Stack(
                          children: [
                            // Source image
                            Image.file(
                              File(vm.sourceImagePath),
                              width: display.width,
                              height: display.height,
                              fit: BoxFit.fill,
                            ),
                            // Crop overlay (IgnorePointer fix is inside)
                            CropOverlay(
                              imageSize: vm.imageSize,
                              displaySize: display,
                              initialCorners: vm.currentCorners,
                              onCornersChanged: vm.updateCorners,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),

        // ── Confirm button ───────────────────────────────────────────────────
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: PrimaryButton(
              label: 'Crop & Continue',
              icon: Icons.crop,
              enabled: !vm.loading && vm.edgeResult != null,
              onTap: vm.confirmCrop,
            ),
          ),
        ),
      ],
    );
  }
}
