import 'package:flutter/material.dart';

// Allergen keys with their icons. Names come from the text map (a_<key>).
// INTEGRATION (Manar): use the same keys in the allergen and synonyms data.
const Map<String, IconData> kAllergenIcons = {
  'nuts': Icons.eco_rounded,
  'milk': Icons.local_drink_rounded,
  'gluten': Icons.bakery_dining_rounded,
  'soy': Icons.grass_rounded,
  'egg': Icons.egg_rounded,
  'fish': Icons.set_meal_rounded,
  'sesame': Icons.grain_rounded,
  'peanut': Icons.nature_rounded,
};

// The three possible results shown to the user.
enum SafetyStatus { safe, unsafe, mayContain }

// Everything the result screen needs to show.
// INTEGRATION (Manar): the matching engine should return this object.
class ScanResultUI {
  final String productName;
  final SafetyStatus status;
  final List<String> matchedAllergens; // keys such as 'milk'
  final String explanation; // why this status was chosen
  final List<String> alternativeProducts; // shown when not safe

  const ScanResultUI({
    required this.productName,
    required this.status,
    this.matchedAllergens = const [],
    required this.explanation,
    this.alternativeProducts = const [],
  });
}
