import 'package:flutter/material.dart';

class CategoryModel {
  final String id;
  final String name;
  final int colorValue;
  final int iconCodePoint;
  final bool isDefault;

  CategoryModel({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconCodePoint,
    this.isDefault = false,
  });

  Color get color => Color(colorValue);
  IconData get icon => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'colorValue': colorValue,
      'iconCodePoint': iconCodePoint,
      'isDefault': isDefault,
    };
  }

  factory CategoryModel.fromMap(String id, Map<String, dynamic> map) {
    return CategoryModel(
      id: id,
      name: map['name'] ?? 'Other',
      colorValue: map['colorValue'] ?? 0xFF6C5CE7,
      iconCodePoint: map['iconCodePoint'] ?? Icons.label_rounded.codePoint,
      isDefault: map['isDefault'] ?? false,
    );
  }

  static List<CategoryModel> defaultCategories() => [
        CategoryModel(
          id: 'personal',
          name: 'Personal',
          colorValue: 0xFF6C5CE7,
          iconCodePoint: Icons.person_rounded.codePoint,
          isDefault: true,
        ),
        CategoryModel(
          id: 'work',
          name: 'Work',
          colorValue: 0xFF0984E3,
          iconCodePoint: Icons.work_rounded.codePoint,
          isDefault: true,
        ),
        CategoryModel(
          id: 'study',
          name: 'Study',
          colorValue: 0xFF00B894,
          iconCodePoint: Icons.school_rounded.codePoint,
          isDefault: true,
        ),
        CategoryModel(
          id: 'shopping',
          name: 'Shopping',
          colorValue: 0xFFE84393,
          iconCodePoint: Icons.shopping_bag_rounded.codePoint,
          isDefault: true,
        ),
        CategoryModel(
          id: 'health',
          name: 'Health',
          colorValue: 0xFFFF7675,
          iconCodePoint: Icons.favorite_rounded.codePoint,
          isDefault: true,
        ),
        CategoryModel(
          id: 'other',
          name: 'Other',
          colorValue: 0xFF636E72,
          iconCodePoint: Icons.category_rounded.codePoint,
          isDefault: true,
        ),
      ];
}
