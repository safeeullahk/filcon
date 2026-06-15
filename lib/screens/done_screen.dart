// ============================================================================
//  views/done/done_screen.dart — pure view for the done step
//  Reads: vm.finalPath, vm.loading
//  Calls: vm.goBack(), then caller handles save/share
// ============================================================================

import 'dart:io';
import 'package:filcon/widgets/primary_button.dart';
import 'package:filcon/widgets/scondary_button.dart';
import 'package:flutter/material.dart';
import '../../viewmodels/scanner_viewmodel.dart';

class DoneScreen extends StatelessWidget {
  final ScannerViewModel vm;

  /// Called when user taps Save — caller decides how to persist

  /// Called when user taps Share — caller decides share mechanism
  final VoidCallback? onShare;

  const DoneScreen({
    super.key,
    required this.vm,
    this.onShare,
  });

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
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: vm.goBack,
                ),
                const Expanded(
                  child: Text(
                    'Scan Complete',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
        ),

        // ── Final image ──────────────────────────────────────────────────────
        Expanded(
          child: vm.finalPath == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(vm.finalPath!),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.grey,
                        size: 48,
                      ),
                    ),
                  ),
                ),
        ),

        // ── Action buttons ───────────────────────────────────────────────────
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'Share',
                    icon: Icons.share,
                    enabled: vm.finalPath != null,
                    onTap: onShare ?? () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
