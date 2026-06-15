// ============================================================================
//  views/filter/filter_screen.dart — pure view for the filter step
//
//  Reads: vm.filterPreviews, vm.selectedFilter, vm.warpedPath, vm.loading
//  Calls: vm.selectFilter(), vm.confirmFilter(), vm.goBack()
//
//  BUG FIX: The large preview was using Image.file() on the warped path.
//  When selectedFilter changes, we now show the thumbnail path (already
//  written to disk by C++) — no extra processing call needed for preview.
// ============================================================================

import 'dart:io';
import 'package:filcon/widgets/filter_carousel.dart';
import 'package:filcon/widgets/primary_button.dart';
import 'package:flutter/material.dart';

import '../../viewmodels/scanner_viewmodel.dart';

class FilterScreen extends StatelessWidget {
  final ScannerViewModel vm;
  const FilterScreen({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final previews = vm.filterPreviews;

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
                    'Choose Filter',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 48), // balance the back button
              ],
            ),
          ),
        ),

        // ── Large preview — shows selected filter thumbnail ─────────────────
        // FIX: use the thumbnail path (already on disk) not warpedPath
        Expanded(
          child: previews == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _PreviewImage(
                      path: vm.previewPath ?? vm.warpedPath!,
                    ),
                  ),
                ),
        ),

        // ── Filter carousel ──────────────────────────────────────────────────
        if (previews != null)
          FilterCarousel(
            previews: previews,
            selected: vm.selectedFilter,
            onFilterSelected: vm.selectFilter,
          ),

        // ── Confirm button ───────────────────────────────────────────────────
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: PrimaryButton(
              label: 'Apply Filter',
              icon: Icons.auto_fix_high,
              enabled: !vm.loading && previews != null,
              onTap: vm.confirmFilter,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Large preview image — checks existence before rendering
// Animates the crossfade when filter changes
// ─────────────────────────────────────────────────────────────────────────────

class _PreviewImage extends StatefulWidget {
  final String path;
  const _PreviewImage({required this.path});

  @override
  State<_PreviewImage> createState() => _PreviewImageState();
}

class _PreviewImageState extends State<_PreviewImage> {
  late Future<bool> _existsFuture;

  @override
  void initState() {
    super.initState();
    _existsFuture = File(widget.path).exists();
  }

  @override
  void didUpdateWidget(_PreviewImage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) {
      setState(() {
        _existsFuture = File(widget.path).exists();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _existsFuture,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF00C2FF)),
          );
        }

        if (snap.data == false) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.broken_image_outlined, color: Colors.grey, size: 48),
                const SizedBox(height: 8),
                Text(
                  'Preview unavailable\n${widget.path}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          );
        }

        // AnimatedSwitcher gives a smooth crossfade between filter previews
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Image.file(
            File(widget.path),
            key: ValueKey(widget.path),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.grey,
              size: 48,
            ),
          ),
        );
      },
    );
  }
}
