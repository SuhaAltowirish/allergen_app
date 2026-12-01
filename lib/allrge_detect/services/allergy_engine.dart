import '../../app_state.dart';
import '../../models.dart';
import '../../strings.dart';
import '../data/allergen_rules.dart';
import 'may_contain_service.dart';
import 'recommendation_service.dart';

// Raw result of matching a product against the user's allergens.
class AllergyAnalysis {
  /// allergen key -> the ingredient that contains it.
  final Map<String, String> definite;

  /// allergen key -> the "may contain" ingredient that mentions it.
  final Map<String, String> traces;

  /// Ingredients that looked like an allergen but were cleared
  /// (e.g. "almond milk" for a milk allergy).
  final List<String> ignored;

  const AllergyAnalysis({
    required this.definite,
    required this.traces,
    required this.ignored,
  });
}

class AllergyEngine {
  final MayContainService _mayContain = MayContainService();
  final RecommendationService _recommendation = RecommendationService();

  static const Map<String, String> _altAr = {
    'Oat Milk': 'حليب الشوفان',
    'Almond Milk': 'حليب اللوز',
    'Coconut Milk': 'حليب جوز الهند',
    'Sunflower Seeds': 'بذور عباد الشمس',
    'Pumpkin Seeds': 'بذور اليقطين',
    'Rice Flour': 'دقيق الأرز',
    'Corn Flour': 'دقيق الذرة',
    'Flax Egg': 'بديل البيض (بذور الكتان)',
    'Applesauce': 'صلصة التفاح',
    'Oat Products': 'منتجات الشوفان',
    'Coconut Products': 'منتجات جوز الهند',
    'Chia Seeds': 'بذور الشيا',
    'Plant Protein': 'بروتين نباتي',
    'Seed Mixes': 'خلطات البذور',
  };

  // Too vague to be a useful suggestion (e.g. "Oat Products" for soy).
  static const Set<String> _vague = {
    'Oat Products',
    'Coconut Products',
    'Plant Protein',
    'Seed Mixes',
  };

  // Kept for compatibility: returns the allergen keys found in the ingredients.
  List<String> detectAllergens({
    required List<String> ingredients,
    required List<String> userAllergens,
  }) {
    return analyze(ingredients: ingredients, userAllergens: userAllergens)
        .definite
        .keys
        .toList();
  }

  Set<String> _userKeys(Iterable<String> userAllergens) => userAllergens
      .map(canonicalAllergenKey)
      .where(kAllergenRules.containsKey)
      .toSet();

  AllergyAnalysis analyze({
    required Iterable<String> ingredients,
    required Iterable<String> userAllergens,
  }) {
    final keys = _userKeys(userAllergens);
    final definite = <String, String>{};
    final traces = <String, String>{};
    final ignored = <String>{};
    var inTrace = false;

    for (final item in ingredients) {
      for (final raw in splitIngredientPhrases(item)) {
        final text = normalizeText(raw);
        if (text.isEmpty) continue;

        // Everything after "may contain" is a trace statement.
        if (_mayContain.isTraceMarker(raw)) inTrace = true;

        for (final key in keys) {
          final r = kAllergenRules[key]!.matchText(text);
          if (r.term != null) {
            (inTrace ? traces : definite).putIfAbsent(key, () => raw.trim());
          } else if (r.excluded) {
            ignored.add(raw.trim());
          }
        }
      }
    }

    traces.removeWhere((k, _) => definite.containsKey(k));

    return AllergyAnalysis(
      definite: definite,
      traces: traces,
      ignored: ignored.toList(),
    );
  }

  String _names(Iterable<String> keys) =>
      keys.map((k) => tr('a_$k')).join(tr('sep'));

  // True when none of the user's allergens appear (not even as traces).
  bool isSafeFor({
    required Iterable<String> ingredients,
    required Iterable<String> userAllergens,
  }) {
    final a = analyze(ingredients: ingredients, userAllergens: userAllergens);
    return a.definite.isEmpty && a.traces.isEmpty;
  }

  // Builds the object the result screen shows.
  ScanResultUI analyzeToScanResultUI({
    required String productName,
    required Iterable<String> ingredients,
    required Iterable<String> userAllergens,
  }) {
    final userKeys = _userKeys(userAllergens);
    final a = analyze(ingredients: ingredients, userAllergens: userKeys);

    late final SafetyStatus status;
    late final List<String> matched;
    late String explanation;

    if (a.definite.isNotEmpty) {
      status = SafetyStatus.unsafe;
      matched = a.definite.keys.toList();
      explanation = tr('exUnsafe')
          .replaceAll('{a}', _names(matched))
          .replaceAll('{i}', a.definite.values.toSet().join(tr('sep')));
    } else if (a.traces.isNotEmpty) {
      status = SafetyStatus.mayContain;
      matched = a.traces.keys.toList();
      explanation = tr('exMay')
          .replaceAll('{a}', _names(matched))
          .replaceAll('{i}', a.traces.values.toSet().join(tr('sep')));
    } else {
      status = SafetyStatus.safe;
      matched = const [];
      explanation = tr('exSafe');
    }

    if (a.ignored.isNotEmpty) {
      explanation =
          '$explanation\n\n${tr('exIgnored').replaceAll('{i}', a.ignored.join(tr('sep')))}';
    }

    return ScanResultUI(
      productName: productName,
      status: status,
      matchedAllergens: matched,
      explanation: explanation,
      alternativeProducts: status == SafetyStatus.safe
          ? const []
          : _alternativesFor(matched, userKeys),
    );
  }

  // Alternatives from AlternativesService that are safe for ALL of the
  // user's allergens (e.g. almond milk is removed for someone allergic to nuts).
  List<String> _alternativesFor(List<String> matched, Set<String> userKeys) {
    final altKeys = matched.map((k) => kAllergenRules[k]!.altKey).toList();
    final all = _recommendation.getRecommendations(altKeys);

    return all.where((alt) {
      if (_vague.contains(alt)) return false;
      return isSafeFor(ingredients: [alt], userAllergens: userKeys);
    }).map((alt) {
      return appState.isArabic ? (_altAr[alt] ?? alt) : alt;
    }).toList();
  }
}
