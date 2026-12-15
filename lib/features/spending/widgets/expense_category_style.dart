import 'package:flutter/material.dart';

import '../../../models/expense.dart';

/// Harmonized Scandinavian Botanical & Warm Candlelight palette for expense
/// categories, indexed in the same order as [ExpenseCategory.values].
class ExpenseCategoryStyle {
  ExpenseCategoryStyle._();

  static const List<Color> _colors = [
    Color(0xFFC4633B), // Food — Warm Terracotta Cinnamon
    Color(0xFF1F6349), // Bills — Deep Scandinavian Pine
    Color(0xFFC89A2E), // Shopping — Champagne Ochre Gold
    Color(0xFF3A6B7C), // Transport — Nordic Fjord Slate
    Color(0xFFB53B42), // Family — Mulled Holly Berry
    Color(0xFF8C4A5E), // Social — Spiced Mulled Plum
    Color(0xFF3E7C71), // Personal — Winter Eucalyptus
    Color(0xFF6B8548), // Lend — Nordic Olive Moss
    Color(0xFF8C8273), // Other — Warm Stone Taupe
  ];

  static const List<IconData> _icons = [
    Icons.restaurant, // Food
    Icons.inventory_outlined, // Bills
    Icons.shopping_cart, // Shopping
    Icons.pedal_bike, // Transport
    Icons.family_restroom, // Family
    Icons.celebration_outlined, // Social
    Icons.person_outline, // Personal
    Icons.handshake_outlined, // Lend
    Icons.more_horiz, // Other
  ];

  static int indexOf(String categoryKey) =>
      ExpenseCategory.allKeys.indexOf(categoryKey);

  static int get otherIndex => indexOf('Other');

  /// Unknown categories ([index] < 0) fall back to the "Other" color.
  static Color colorAt(int index) {
    final effective = index >= 0 ? index : otherIndex;
    return _colors[(effective < 0 ? 0 : effective) % _colors.length];
  }

  static IconData iconAt(int index) =>
      index >= 0 && index < _icons.length ? _icons[index] : Icons.more_horiz;
}
