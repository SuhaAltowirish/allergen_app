import '../data/allergen_rules.dart';

// Detects "may contain / traces of" statements on labels.
class MayContainService {
  static final List<String> _markers = [
    'may contain',
    'might contain',
    'traces of',
    'trace of',
    'produced in a facility',
    'processed in a facility',
    'manufactured in a facility',
    'made in a facility',
    'produced in a factory',
    'manufactured in a factory',
    'shared equipment',
    'same equipment',
    'processed on equipment',
    'produced on equipment',
    'manufactured on equipment',
    'قد يحتوي',
    'قد تحتوي',
    'آثار من',
    'يحتوي على آثار',
    'ينتج في مصنع',
    'يصنع في مصنع',
  ].map(normalizeText).toList();

  /// True when [text] is a "may contain"-style statement.
  bool isTraceMarker(String text) {
    final t = ' ${normalizeText(text)} ';
    return _markers.any((m) => t.contains(' $m '));
  }

  bool hasMayContain(List<String> ingredients) {
    return ingredients.any(isTraceMarker);
  }
}
