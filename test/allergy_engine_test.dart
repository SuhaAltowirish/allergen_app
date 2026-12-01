import 'package:flutter_test/flutter_test.dart';

import 'package:allergen_app/allrge_detect/data/allergen_rules.dart';
import 'package:allergen_app/allrge_detect/services/allergy_engine.dart';
import 'package:allergen_app/app_state.dart';
import 'package:allergen_app/models.dart';

void main() {
  final engine = AllergyEngine();

  setUp(() {
    appState.lang = AppLang.english;
  });

  ScanResultUI run(List<String> ingredients, List<String> user) =>
      engine.analyzeToScanResultUI(
        productName: 'Test product',
        ingredients: ingredients,
        userAllergens: user,
      );

  group('Milk vs plant milk', () {
    test('cow milk is unsafe for a milk allergy', () {
      final r = run(['Whole Milk', 'Sugar'], ['milk']);
      expect(r.status, SafetyStatus.unsafe);
      expect(r.matchedAllergens, ['milk']);
    });

    test('almond milk is NOT unsafe for a milk allergy', () {
      final r = run(['Almond Milk', 'Water', 'Sugar'], ['milk']);
      expect(r.status, SafetyStatus.safe);
      expect(r.matchedAllergens, isEmpty);
    });

    test('oat / soy / coconut milk are safe for a milk allergy', () {
      for (final p in ['Oat Milk', 'Soy milk', 'Coconut Milk', 'Rice Milk']) {
        expect(run([p], ['milk']).status, SafetyStatus.safe, reason: p);
      }
    });

    test('cocoa butter, shea butter and coconut cream are not dairy', () {
      final r = run(['Coconut Cream', 'Cocoa Butter', 'Shea Butter'], ['milk']);
      expect(r.status, SafetyStatus.safe);
    });

    test('dairy derivatives are still unsafe', () {
      for (final p in ['Whey Protein', 'Casein', 'Butter', 'Ice cream']) {
        expect(run([p], ['milk']).status, SafetyStatus.unsafe, reason: p);
      }
    });

    test('Arabic: plant milk safe, cow milk unsafe', () {
      expect(run(['حليب اللوز', 'ماء'], ['milk']).status, SafetyStatus.safe);
      expect(run(['الحليب كامل الدسم'], ['milk']).status, SafetyStatus.unsafe);
      expect(run(['زبدة الفول السوداني'], ['milk']).status, SafetyStatus.safe);
    });

    test('almond milk is flagged for a nut allergy only', () {
      final r = run(['Almond Milk'], ['milk', 'nuts']);
      expect(r.status, SafetyStatus.unsafe);
      expect(r.matchedAllergens, ['nuts']);
    });

    test('milk alternatives respect the other allergens', () {
      final r = run(['Whole Milk'], ['milk', 'nuts']);
      expect(r.alternativeProducts, contains('Oat Milk'));
      expect(r.alternativeProducts, isNot(contains('Almond Milk')));
    });
  });

  group('Other allergens', () {
    test('coconut and nutmeg are not tree nuts', () {
      expect(run(['Coconut', 'Nutmeg'], ['nuts']).status, SafetyStatus.safe);
    });

    test('eggplant is not egg', () {
      expect(run(['Eggplant'], ['egg']).status, SafetyStatus.safe);
    });

    test('almond flour: nuts yes, gluten no', () {
      expect(run(['Almond Flour'], ['nuts']).status, SafetyStatus.unsafe);
      expect(run(['Almond Flour'], ['gluten']).status, SafetyStatus.safe);
    });

    test('gluten free claim', () {
      expect(run(['Gluten free pasta'], ['gluten']).status, SafetyStatus.safe);
      expect(run(['Wheat Flour'], ['gluten']).status, SafetyStatus.unsafe);
    });

    test('peanut butter is peanut, not milk', () {
      expect(run(['Peanut Butter'], ['peanut']).status, SafetyStatus.unsafe);
      expect(run(['Peanut Butter'], ['milk']).status, SafetyStatus.safe);
    });

    test('legacy names still work', () {
      final found = engine.detectAllergens(
        ingredients: ['Whey', 'Sugar'],
        userAllergens: ['Milk'],
      );
      expect(found, ['milk']);
    });
  });

  group('Product from the database (Oreo)', () {
    const oreo = [
      'Unbleached enriched flour',
      'Sugar',
      'Palm and/or canola oil',
      'Cocoa',
      'Soy lecithin',
    ];

    test('soy and gluten are detected', () {
      expect(run(oreo, ['soy']).matchedAllergens, ['soy']);
      expect(run(oreo, ['gluten']).matchedAllergens, ['gluten']);
      expect(run(oreo, ['milk']).status, SafetyStatus.safe);
    });

    test('vague generic alternatives are not suggested', () {
      expect(run(['Soy lecithin'], ['soy']).alternativeProducts, isEmpty);
    });

    test('isSafeFor', () {
      expect(engine.isSafeFor(ingredients: ['Sugar', 'Cocoa'], userAllergens: ['soy']), isTrue);
      expect(engine.isSafeFor(ingredients: oreo, userAllergens: ['soy']), isFalse);
    });
  });

  group('May contain', () {
    test('trace statement for a selected allergen', () {
      final r = run(['Sugar', 'May contain: peanuts'], ['peanut']);
      expect(r.status, SafetyStatus.mayContain);
      expect(r.matchedAllergens, ['peanut']);
    });

    test('trace statement for another allergen is ignored', () {
      final r = run(['Sugar', 'May contain traces of soy'], ['milk']);
      expect(r.status, SafetyStatus.safe);
    });

    test('a real ingredient wins over a trace', () {
      final r = run(['Milk powder', 'May contain milk'], ['milk']);
      expect(r.status, SafetyStatus.unsafe);
    });
  });

  group('Text helpers', () {
    test('splitIngredientPhrases keeps phrases together', () {
      final list = splitIngredientPhrases(
          'Ingredients: Water, Almond Milk (7%), Sugar.\nMay contain traces of Soy');
      expect(list, [
        'Water',
        'Almond Milk',
        'Sugar',
        'May contain traces of Soy',
      ]);
    });
  });
}
