import 'dart:io';

import 'package:flutter/material.dart';

class PageThumbnail extends StatelessWidget {
  final String imagePath;

  const PageThumbnail({
    super.key,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8),
      width: 100,
      height: 140,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
      ),
      child: Image.file(
        File(imagePath),
        fit: BoxFit.cover,
      ),
    );
  }
}
