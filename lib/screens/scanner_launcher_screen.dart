import 'package:filcon/widgets/appbar.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'scanner_screen.dart';

class ScannerLauncherScreen extends StatelessWidget {
  const ScannerLauncherScreen({super.key});

  Future<void> _openCamera(BuildContext context) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 100,
    );

    if (file == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScannerScreen(
          imagePath: file.path,
        ),
      ),
    );
  }

  Future<void> _openGallery(BuildContext context) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );

    if (file == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScannerScreen(
          imagePath: file.path,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Text(
              "Choose Source",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 30),

            // CAMERA BUTTON
            _OptionCard(
              icon: Icons.camera_alt,
              title: "Camera",
              subtitle: "Capture a new document",
              onTap: () => _openCamera(context),
            ),

            const SizedBox(height: 16),

            // GALLERY BUTTON
            _OptionCard(
              icon: Icons.photo_library,
              title: "Gallery",
              subtitle: "Pick existing image",
              onTap: () => _openGallery(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF00C2FF), width: 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF00C2FF), size: 32),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
