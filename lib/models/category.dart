import 'package:flutter/material.dart';
import '../utils/contrast_utils.dart';

class Category {
  final String id;
  final String name;
  final String colorHex;

  const Category({
    required this.id,
    required this.name,
    required this.colorHex,
  });

  Color get color => ContrastUtils.parseHex(colorHex);

  Color get textColor => ContrastUtils.optimalTextColor(color);

  Category copyWith({
    String? id,
    String? name,
    String? colorHex,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'colorHex': colorHex,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? 'General',
      colorHex: map['colorHex'] as String? ?? '#4F6BFF',
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory Category.fromJson(Map<String, dynamic> json) => Category.fromMap(json);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Category &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
