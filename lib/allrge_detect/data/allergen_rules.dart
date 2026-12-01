// Allergen matching rules + text helpers used by the AllergyEngine.
//
// Each rule has:
//  - terms:      words/phrases (English + Arabic) that indicate the allergen.
//  - exclusions: phrases that LOOK like the allergen but are not
//                (e.g. "almond milk" is not dairy milk, "cocoa butter" is not butter,
//                "coconut" is not a tree nut, "eggplant" is not egg, "gluten free").
//
// Matching is done on whole words after normalisation, so "coconut" never
// matches "nut" and "eggplant" never matches "egg".

/// Lower-cases, removes Arabic diacritics, unifies Arabic letter variants,
/// removes punctuation, strips Arabic "ال" prefixes and English plural "s".
String normalizeText(String input) {
  var s = input.toLowerCase();
  s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
  s = s
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه');
  s = s.replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ');
  final tokens = s.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
  return tokens.map(_stem).join(' ');
}

final RegExp _arabicWord = RegExp(r'^[\u0600-\u06FF]+$');

String _stem(String t) {
  if (_arabicWord.hasMatch(t)) {
    for (final p in const ['وال', 'بال', 'لل', 'ال']) {
      if (t.startsWith(p) && t.length - p.length >= 3) {
        return t.substring(p.length);
      }
    }
    return t;
  }
  if (t.length > 3 && t.endsWith('s') && !t.endsWith('ss')) {
    return t.substring(0, t.length - 1);
  }
  return t;
}

/// Splits raw label text (or one Firebase ingredient string) into ingredient
/// phrases. "Water, Almond Milk (7%), Sugar" -> [Water, Almond Milk, Sugar].
List<String> splitIngredientPhrases(String raw) {
  var t = raw.replaceAll(RegExp(r'[\r\n]+'), ' ');
  t = t.replaceAll(RegExp(r'[()\[\]{}]'), ',');

  const skip = {
    'ingredient',
    'ingredients',
    'contain',
    'contains',
    'مكونات',
    'المكونات',
  };

  final out = <String>[];
  final seen = <String>{};

  for (final part in t.split(RegExp(r'[,;:،؛•·.|/]'))) {
    final cleaned = part.replaceAll(RegExp(r'[0-9%]+'), ' ').trim();
    final n = normalizeText(cleaned);
    if (n.length < 2 || skip.contains(n) || !seen.add(n)) continue;
    out.add(cleaned);
  }
  return out;
}

/// Maps older / alternative names to the keys used by the UI.
String canonicalAllergenKey(String raw) {
  final k = raw.trim().toLowerCase();
  const alias = {
    'tree nuts': 'nuts',
    'tree nut': 'nuts',
    'nut': 'nuts',
    'wheat': 'gluten',
    'dairy': 'milk',
    'eggs': 'egg',
    'soya': 'soy',
    'peanuts': 'peanut',
  };
  return alias[k] ?? k;
}

class AllergenRule {
  /// UI key (same keys as `tr('a_<key>')` and `kAllergenIcons`).
  final String key;

  /// Key used by AlternativesService.
  final String altKey;

  final List<String> _terms;
  final List<String> _exclusions;

  AllergenRule({
    required this.key,
    required this.altKey,
    required List<String> terms,
    required List<String> exclusions,
  })  : _terms = terms.map(normalizeText).where((e) => e.isNotEmpty).toList(),
        _exclusions =
            exclusions.map(normalizeText).where((e) => e.isNotEmpty).toList();

  String? _find(String padded) {
    for (final t in _terms) {
      if (padded.contains(' $t ')) return t;
    }
    return null;
  }

  /// [normalized] must already be passed through [normalizeText].
  /// term     = the matched term (null when nothing matched).
  /// excluded = true when the text looked like the allergen but an exclusion
  ///            (e.g. "almond milk" for milk) cancelled the match.
  ({String? term, bool excluded}) matchText(String normalized) {
    final padded = ' $normalized ';
    final before = _find(padded);
    if (before == null) return (term: null, excluded: false);

    var stripped = padded;
    for (final ex in _exclusions) {
      final pattern = ' $ex ';
      while (stripped.contains(pattern)) {
        stripped = stripped.replaceFirst(pattern, ' ');
      }
    }

    final after = _find(stripped);
    return (term: after, excluded: after == null);
  }
}

final Map<String, AllergenRule> kAllergenRules = {
  'nuts': AllergenRule(
    key: 'nuts',
    altKey: 'Tree Nuts',
    terms: [
      'almond',
      'walnut',
      'cashew',
      'pistachio',
      'hazelnut',
      'pecan',
      'macadamia',
      'brazil nut',
      'pine nut',
      'chestnut',
      'tree nut',
      'nut',
      'praline',
      'marzipan',
      'nougat',
      'gianduja',
      'لوز',
      'جوز',
      'كاجو',
      'فستق',
      'بندق',
      'بيكان',
      'مكاداميا',
      'مكسرات',
      'صنوبر',
      'كستناء',
      'مارزيبان',
    ],
    exclusions: [
      'nut free',
      'free from nuts',
      'water chestnut',
      'جوز الهند',
      'جوز الطيب',
      'فستق حقل',
      'فستق سوداني',
      'فستق العبيد',
      'بدون مكسرات',
      'خالي من المكسرات',
    ],
  ),
  'milk': AllergenRule(
    key: 'milk',
    altKey: 'Milk',
    terms: [
      'milk',
      'whey',
      'casein',
      'caseinate',
      'lactose',
      'lactoglobulin',
      'lactalbumin',
      'cream',
      'butter',
      'ghee',
      'cheese',
      'yogurt',
      'yoghurt',
      'curd',
      'kefir',
      'buttermilk',
      'dairy',
      'paneer',
      'لبن',
      'حليب',
      'جبن',
      'جبنه',
      'زبده',
      'سمن',
      'قشده',
      'كريمه',
      'زبادي',
      'لبنه',
      'كازين',
      'لاكتوز',
      'اقط',
      'قيمر',
      'روب',
    ],
    exclusions: [
      'almond milk',
      'oat milk',
      'soy milk',
      'soya milk',
      'rice milk',
      'coconut milk',
      'cashew milk',
      'hazelnut milk',
      'pea milk',
      'hemp milk',
      'nut milk',
      'plant milk',
      'plant based milk',
      'vegan milk',
      'coconut cream',
      'creamed coconut',
      'cocoa butter',
      'cacao butter',
      'shea butter',
      'peanut butter',
      'almond butter',
      'nut butter',
      'cashew butter',
      'seed butter',
      'sunflower butter',
      'coconut butter',
      'mango butter',
      'butter bean',
      'butternut',
      'cream of tartar',
      'vegan cheese',
      'vegan butter',
      'plant butter',
      'dairy free',
      'milk free',
      'free from milk',
      'free from dairy',
      'milk thistle',
      'lactose free',
      'حليب اللوز',
      'حليب جوز الهند',
      'حليب الشوفان',
      'حليب الصويا',
      'حليب الارز',
      'حليب الكاجو',
      'حليب البندق',
      'حليب نباتي',
      'لبن جوز الهند',
      'كريمه جوز الهند',
      'كريمه نباتيه',
      'زبده الكاكاو',
      'زبده الفول السوداني',
      'زبده اللوز',
      'زبده الشيا',
      'زبده المكسرات',
      'جبن نباتي',
      'سمن نباتي',
      'خالي من الحليب',
      'خالي من الالبان',
      'بدون حليب',
    ],
  ),
  'gluten': AllergenRule(
    key: 'gluten',
    altKey: 'Wheat',
    terms: [
      'wheat',
      'gluten',
      'semolina',
      'flour',
      'barley',
      'rye',
      'malt',
      'spelt',
      'kamut',
      'durum',
      'couscous',
      'bulgur',
      'farina',
      'seitan',
      'triticale',
      'breadcrumb',
      'bread crumb',
      'قمح',
      'جلوتين',
      'سميد',
      'طحين',
      'دقيق',
      'شعير',
      'جاودار',
      'برغل',
      'كسكس',
      'مالت',
      'سيتان',
    ],
    exclusions: [
      'gluten free',
      'wheat free',
      'free from gluten',
      'rice flour',
      'corn flour',
      'maize flour',
      'potato flour',
      'tapioca flour',
      'cassava flour',
      'almond flour',
      'coconut flour',
      'chickpea flour',
      'gram flour',
      'soy flour',
      'peanut flour',
      'buckwheat flour',
      'sorghum flour',
      'دقيق الارز',
      'دقيق الذره',
      'دقيق اللوز',
      'دقيق جوز الهند',
      'دقيق الحمص',
      'دقيق الصويا',
      'دقيق البطاطس',
      'دقيق الكسافا',
      'خالي من الجلوتين',
      'بدون جلوتين',
    ],
  ),
  'soy': AllergenRule(
    key: 'soy',
    altKey: 'Soy',
    terms: [
      'soy',
      'soya',
      'soybean',
      'soja',
      'edamame',
      'tofu',
      'tempeh',
      'miso',
      'shoyu',
      'tamari',
      'natto',
      'صويا',
      'توفو',
      'تمبيه',
      'ميزو',
    ],
    exclusions: [
      'soy free',
      'free from soy',
      'خالي من الصويا',
      'بدون صويا',
    ],
  ),
  'egg': AllergenRule(
    key: 'egg',
    altKey: 'Egg',
    terms: [
      'egg',
      'albumin',
      'albumen',
      'ovalbumin',
      'ovomucoid',
      'lysozyme',
      'mayonnaise',
      'meringue',
      'eggnog',
      'بيض',
      'بيضه',
      'البومين',
      'مايونيز',
      'ميرنج',
    ],
    exclusions: [
      'egg free',
      'free from egg',
      'خالي من البيض',
      'بدون بيض',
    ],
  ),
  'fish': AllergenRule(
    key: 'fish',
    altKey: 'Fish',
    terms: [
      'fish',
      'salmon',
      'tuna',
      'cod',
      'anchovy',
      'anchovies',
      'sardine',
      'mackerel',
      'trout',
      'haddock',
      'tilapia',
      'herring',
      'surimi',
      'worcestershire',
      'pollock',
      'سمك',
      'سلمون',
      'تونه',
      'تونا',
      'سردين',
      'انشوجه',
      'ماكريل',
      'هامور',
      'بلطي',
    ],
    exclusions: [
      'fish free',
      'free from fish',
      'خالي من السمك',
      'بدون سمك',
    ],
  ),
  'sesame': AllergenRule(
    key: 'sesame',
    altKey: 'Sesame',
    terms: [
      'sesame',
      'tahini',
      'tahina',
      'sesamum',
      'gingelly',
      'benne',
      'halva',
      'halawa',
      'سمسم',
      'طحينه',
      'طحينيه',
    ],
    exclusions: [
      'sesame free',
      'free from sesame',
      'خالي من السمسم',
      'بدون سمسم',
    ],
  ),
  'peanut': AllergenRule(
    key: 'peanut',
    altKey: 'Peanut',
    terms: [
      'peanut',
      'groundnut',
      'arachis',
      'monkey nut',
      'فول سوداني',
      'فستق حقل',
      'فستق سوداني',
      'فستق العبيد',
    ],
    exclusions: [
      'peanut free',
      'free from peanut',
      'خالي من الفول السوداني',
      'بدون فول سوداني',
    ],
  ),
};
