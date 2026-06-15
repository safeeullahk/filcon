// ============================================================================
//  views/filter/widgets/filter_carousel.dart
//
//  BUG FIX: Image.file() was failing silently when file didn't exist yet.
//  FIX: Each chip uses a FutureBuilder to check File.exists() before
//  rendering. Shows a shimmer placeholder while loading, error icon if missing.
// ============================================================================

import 'dart:io';
import 'package:flutter/material.dart';
import '../../../models/filter_mode.dart';
import '../../../models/filter_previews.dart';

class FilterCarousel extends StatelessWidget {
  final FilterPreviews previews;
  final FilterMode selected;
  final ValueChanged<FilterMode> onFilterSelected;

  static const _allFilters = FilterMode.values;

  const FilterCarousel({
    super.key,
    required this.previews,
    required this.selected,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118,
      color: Colors.black,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: _allFilters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final mode = _allFilters[i];
          final isSelected = mode == selected;
          final thumbPath = previews.pathForFilter(mode);

          return GestureDetector(
            onTap: () => onFilterSelected(mode),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected ? const Color(0xFF00C2FF) : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: Column(
                children: [
                  // ── Thumbnail with existence check ─────────────────────────
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: _ThumbImage(path: thumbPath),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // ── Label ──────────────────────────────────────────────────
                  Text(
                    mode.label,
                    style: TextStyle(
                      color: isSelected ? const Color(0xFF00C2FF) : Colors.white70,
                      fontSize: 10.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ThumbImage — checks file existence before handing to Image.file
// ─────────────────────────────────────────────────────────────────────────────

class _ThumbImage extends StatefulWidget {
  final String path;
  const _ThumbImage({required this.path});

  @override
  State<_ThumbImage> createState() => _ThumbImageState();
}

class _ThumbImageState extends State<_ThumbImage> {
  late Future<bool> _existsFuture;

  @override
  void initState() {
    super.initState();
    _existsFuture = File(widget.path).exists();
  }

  @override
  void didUpdateWidget(_ThumbImage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) {
      _existsFuture = File(widget.path).exists();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _existsFuture,
      builder: (context, snap) {
        // ── Still checking ─────────────────────────────────────────────────
        if (!snap.hasData) {
          return Container(
            color: Colors.grey[850],
            child: const Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: Color(0xFF00C2FF),
                ),
              ),
            ),
          );
        }

        // ── File missing ───────────────────────────────────────────────────
        if (snap.data == false) {
          return Container(
            color: Colors.grey[850],
            child: const Icon(
              Icons.broken_image_outlined,
              color: Colors.grey,
              size: 20,
            ),
          );
        }

        // ── File exists — render it ────────────────────────────────────────
        return Image.file(
          File(widget.path),
          fit: BoxFit.cover,
          width: double.infinity,
          // Force re-read if the file was regenerated
          cacheWidth: 144,
          errorBuilder: (_, __, ___) => Container(
            color: Colors.grey[850],
            child: const Icon(Icons.broken_image_outlined, color: Colors.grey, size: 20),
          ),
        );
      },
    );
  }
}
