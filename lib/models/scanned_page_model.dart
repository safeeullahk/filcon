import 'package:filcon/models/edit_action_model.dart';

class ScannedPageModel {
  final String originalPath;
  String? previewPath;
  List<EditAction> stack;

  ScannedPageModel({
    required this.originalPath,
    this.previewPath,
    required this.stack,
  });
}
