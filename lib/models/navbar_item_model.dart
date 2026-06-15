// models/navbar_item_model.dart
import 'package:flutter/material.dart';

enum ToolType {
  conversion,
  pdfCreator,
  imageEditor,
  // Add more tools here
}

class NavbarItemModel {
  final ToolType type;
  final String label;
  final IconData icon;
  final Widget screen;
  final String description;

  NavbarItemModel({
    required this.type,
    required this.label,
    required this.icon,
    required this.screen,
    required this.description,
  });
}
