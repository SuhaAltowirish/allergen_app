import 'package:flutter/material.dart';

// Allergen keys with their icons. Names come from the text map (a_<key>).
// INTEGRATION (Manar): use the same keys in the allergen and synonyms data.
// The keys here are the ones saved in Firebase for each user.
const Map<String, IconData> kAllergenIcons = {
  'nuts': Icons.park_rounded,
  'milk': Icons.local_drink_rounded,
  'gluten': Icons.grass_rounded,
  'soy': Icons.spa_rounded,
  'egg': Icons.egg_rounded,
  'fish': Icons.set_meal_rounded,
  'sesame': Icons.grain_rounded,
  'peanut': Icons.eco_rounded,
};

// Product categories exactly as saved in Firebase (field "category").
// The user picks one when typing / photographing ingredients, so that
// alternatives come from real products of the same category.
const List<String> kProductCategories = [
  'Biscuits & Snacks',
  'Chocolates & Sweets',
  'Beverages',
  'Canned & Seafood',
  'Sauces & Condiments',
  'Bakery & Bread',
];

// Allergen keywords (kept from the data work). The matching engine now uses
// the richer rules in allrge_detect/data/allergen_rules.dart.
Map<String, List<String>> allergens = {
  // المكسرات
  "Tree Nuts": [
    "Almond",
    "Walnut",
    "Cashew",
    "Pistachio",
    "Hazelnut",
    "Pecan",
    "Macadamia",
    "Brazil Nut",
    "Nut"
  ],

  // الفول السوداني
  "Peanut": [
    "Peanut",
    "Groundnut",
    "Peanut Butter",
    "Peanut Flour",
    "Peanut Oil"
  ],

  // السمسم
  "Sesame": ["Sesame", "Sesame Seed", "Tahini", "Sesamum"],

  // الحليب
  "Milk": [
    "Milk",
    "Whey",
    "Casein",
    "Caseinate",
    "Lactose",
    "Milk Powder",
    "Butter Milk",
    "Cream",
    "Cheese"
  ],

  // البيض
  "Egg": ["Egg", "Albumin", "Egg White", "Egg Yolk"],

  // القمح
  "Wheat": ["Wheat", "Gluten", "Semolina", "Flour", "Wheat Starch"],

  // السمك
  "Fish": ["Fish", "Salmon", "Tuna", "Cod", "Anchovy", "Sardine"],

  // الصويا
  "Soy": ["Soy", "Soybean", "Soy Flour", "Soy Protein", "Soy Lecithin"],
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
