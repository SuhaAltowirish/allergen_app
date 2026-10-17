import '../data/allergens_data.dart';

class AllergyEngine {

  List<String> detectAllergens({
    required List<String> ingredients,
    required List<String> userAllergens,
  }) {

    List<String> detected = [];

    for (String allergen in userAllergens) {

      List<String> keywords =
          AllergenData.allergens[allergen] ?? [];

      for (String ingredient in ingredients) {

        for (String keyword in keywords) {

          if (ingredient
              .toLowerCase()
              .contains(
                  keyword.toLowerCase())) {

            detected.add(allergen);
          }
        }
      }
    }

    return detected.toSet().toList();
  }
}