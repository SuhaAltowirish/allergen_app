import 'package:flutter_test/flutter_test.dart';
import 'package:allergen_app/allrge_detect/services/allergy_engine.dart';
import 'package:allergen_app/models.dart';

void main() {
  group('AllergyEngine Multi-Allergen Safety Tests', () {
    test('Should return Unsafe when exact allergen is present', () {
      final ingredients = ['water', 'sugar', 'milk powder', 'cocoa'];
      final userAllergens = {'Milk'};

      final result = AllergyEngine.analyzeToScanResultUI(
        ingredients: ingredients,
        userAllergens: userAllergens,
      );

      expect(result.status, SafetyStatus.unsafe);
      expect(result.matchedAllergens, contains('Milk'));
    });

    test('Should return Safe when no allergens match user profile', () {
      final ingredients = ['water', 'sugar', 'salt', 'lemon juice'];
      final userAllergens = {'Milk', 'Peanut'};

      final result = AllergyEngine.analyzeToScanResultUI(
        ingredients: ingredients,
        userAllergens: userAllergens,
      );

      expect(result.status, SafetyStatus.safe);
      expect(result.matchedAllergens.isEmpty, isTrue);
    });

    test('Should return May Contain when cross-contamination keyword exists', () {
      final ingredients = ['sugar', 'cocoa', 'may contain traces of milk'];
      final userAllergens = {'Milk'};

      final result = AllergyEngine.analyzeToScanResultUI(
        ingredients: ingredients,
        userAllergens: userAllergens,
      );

      expect(result.status, SafetyStatus.mayContain);
      expect(result.matchedAllergens, contains('Milk'));
    });

    test('CRITICAL: Multi-Allergy Conflict Filter (Milk + Tree Nuts)', () {
      // User is allergic to BOTH Milk and Tree Nuts
      final ingredients = ['pasteurized whole milk', 'sugar'];
      final userAllergens = {'Milk', 'Tree Nuts'};

      final result = AllergyEngine.analyzeToScanResultUI(
        ingredients: ingredients,
        userAllergens: userAllergens,
      );

      expect(result.status, SafetyStatus.unsafe);
      expect(result.matchedAllergens, contains('Milk'));

      // Check Safe Alternatives
      final safeNames = result.safeAlternatives.map((a) => a.nameEn).toList();
      final excludedNames = result.excludedAlternatives.map((e) => e.key.nameEn).toList();

      // Almond Milk MUST NOT be in safe alternatives because user has Tree Nuts allergy!
      expect(safeNames, isNot(contains('Almond Milk')));
      // Almond Milk MUST be in excluded list
      expect(excludedNames, contains('Almond Milk'));

      // Safe alternatives should include Oat Milk, Coconut Milk, or Rice Milk
      expect(safeNames, contains('Oat Milk'));
      expect(safeNames, contains('Coconut Milk'));
    });

    test('Arabic diacritics and letter variants normalization', () {
      // Ingredients with Tashkeel, Hamza variations, and Taa Marbouta
      final ingredients = ['مَاءٌ', 'سُكَّر', 'حَلِيبٌ مُجَفَّف', 'شُوكُولَاتَة'];
      final userAllergens = {'Milk'};

      final result = AllergyEngine.analyzeToScanResultUI(
        ingredients: ingredients,
        userAllergens: userAllergens,
        isArabic: true,
      );

      expect(result.status, SafetyStatus.unsafe);
      expect(result.matchedAllergens, contains('Milk'));
    });

    test('Arabic Precautionary Warning test', () {
      final ingredients = ['دقيق الأرز', 'قد يحتوي على آثار من الفول السوداني'];
      final userAllergens = {'Peanut'};

      final result = AllergyEngine.analyzeToScanResultUI(
        ingredients: ingredients,
        userAllergens: userAllergens,
        isArabic: true,
      );

      expect(result.status, SafetyStatus.mayContain);
      expect(result.matchedAllergens, contains('Peanut'));
    });
  });
}
