import '../models/result_model.dart';

class StatusService {

  ProductStatus determineStatus({
    required List<String> detectedAllergens,
    required bool mayContain,
  }) {

    if (detectedAllergens.isNotEmpty) {
      return ProductStatus.unsafe;
    }

    if (mayContain) {
      return ProductStatus.mayContain;
    }

    return ProductStatus.safe;
  }
}