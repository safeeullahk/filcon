// models/pdf_document_model.dart
import 'package:flutter/material.dart';

class PdfDocumentModel {
  final String title;
  final String content;
  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final double fontSize;
  final Color textColor;
  final TextAlign textAlign;
  final DateTime createdAt;

  PdfDocumentModel({
    required this.title,
    required this.content,
    required this.isBold,
    required this.isItalic,
    required this.isUnderline,
    required this.fontSize,
    required this.textColor,
    required this.textAlign,
    required this.createdAt,
  });

  int get characterCount => content.length;

  PdfDocumentModel copyWith({
    String? title,
    String? content,
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    double? fontSize,
    Color? textColor,
    TextAlign? textAlign,
    DateTime? createdAt,
  }) {
    return PdfDocumentModel(
      title: title ?? this.title,
      content: content ?? this.content,
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderline: isUnderline ?? this.isUnderline,
      fontSize: fontSize ?? this.fontSize,
      textColor: textColor ?? this.textColor,
      textAlign: textAlign ?? this.textAlign,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
