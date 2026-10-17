import 'alternatives_service.dart';

class RecommendationService {

  List<String> getRecommendations(
      List<String> detectedAllergens) {

    List<String> recommendations = [];

    for (String allergen in detectedAllergens) {

      List<String>? alternatives =
          AlternativesService.alternatives[allergen];

      if (alternatives != null) {
        recommendations.addAll(alternatives);
      }
    }

    return recommendations.toSet().toList();
  }
}