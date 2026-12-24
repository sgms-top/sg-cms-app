import 'package:flutter/material.dart';

class NoteModel {
  final String id;
  final String content;
  final String color;
  final bool isPinned;
  final String? createdAt;
  final String? updatedAt;

  NoteModel({
    required this.id,
    required this.content,
    required this.color,
    required this.isPinned,
    this.createdAt,
    this.updatedAt,
  });

  static const List<String> allowedColors = [
    'amber',
    'blue',
    'emerald',
    'rose',
    'violet',
    'slate',
  ];

  static Color colorForName(String name) {
    switch (name.toLowerCase()) {
      case 'blue':
        return const Color(0xFF3B82F6);
      case 'emerald':
        return const Color(0xFF10B981);
      case 'rose':
        return const Color(0xFFF43F5E);
      case 'violet':
        return const Color(0xFF8B5CF6);
      case 'slate':
        return const Color(0xFF64748B);
      case 'amber':
      default:
        return const Color(0xFFF59E0B);
    }
  }

  factory NoteModel.fromJson(Map<String, dynamic> json) {
    final rawColor = json['color']?.toString().toLowerCase() ?? 'amber';
    return NoteModel(
      id: json['id']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      color: allowedColors.contains(rawColor) ? rawColor : 'amber',
      isPinned: json['is_pinned'] == true || json['is_pinned'] == 1,
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }
}
