class MayContainService {

  bool hasMayContain(List<String> ingredients) {

    for (String ingredient in ingredients) {

      if (ingredient.toLowerCase().contains("may contain")) {
        return true;
      }

      if (ingredient.toLowerCase().contains("may contain traces")) {
        return true;
      }
    }

    return false;
  }
}