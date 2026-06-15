// viewmodels/navbar_viewmodel.dart
import 'package:filcon/screens/file_converter_screen.dart';
import 'package:filcon/screens/pdf_creator_screen.dart';
import 'package:filcon/screens/scanner_launcher_screen.dart';
import 'package:filcon/screens/scanner_screen.dart';
import 'package:flutter/material.dart';
import '../models/navbar_item_model.dart';

class NavbarViewModel extends ChangeNotifier {
  ToolType _selectedTool = ToolType.conversion;
  int _selectedIndex = 0;

  // Getters
  ToolType get selectedTool => _selectedTool;
  int get selectedIndex => _selectedIndex;

  // All available tools
  List<NavbarItemModel> get tools => [
        NavbarItemModel(
          type: ToolType.conversion,
          label: 'Convert',
          icon: Icons.transform_rounded,
          screen: const FileConverterScreen(),
          description: 'Convert files between formats',
        ),
        NavbarItemModel(
          type: ToolType.pdfCreator,
          label: 'PDF',
          icon: Icons.description_rounded,
          screen: const PdfCreatorScreen(),
          description: 'Create PDF documents',
        ),
        NavbarItemModel(
          type: ToolType.imageEditor,
          label: 'Image',
          icon: Icons.image_rounded,
          screen: const ScannerLauncherScreen(),
          description: 'Edit images',
        ),
      ];

  // Select tool by type
  void selectTool(ToolType toolType) {
    _selectedTool = toolType;
    _selectedIndex = tools.indexWhere((t) => t.type == toolType);
    notifyListeners();
  }

  // Select tool by index
  void selectToolByIndex(int index) {
    if (index >= 0 && index < tools.length) {
      _selectedTool = tools[index].type;
      _selectedIndex = index;
      notifyListeners();
    }
  }

  // Get current tool info
  NavbarItemModel get currentTool {
    return tools.firstWhere((t) => t.type == _selectedTool);
  }
}
