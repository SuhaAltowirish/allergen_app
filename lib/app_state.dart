import 'package:flutter/material.dart';

// Keeps the language, the user name and the selected allergens in memory.
// INTEGRATION (Ghala): load and save the user and the allergens in Firebase.
class AppState extends ChangeNotifier {
  bool isArabic = true;
  String userName = '';
  Set<String> allergens = {};

  void toggleLang() {
    isArabic = !isArabic;
    notifyListeners();
  }

  void setUser(String n) {
    userName = n;
    notifyListeners();
  }

  void setAllergens(Set<String> s) {
    allergens = s;
    notifyListeners();
  }
}

final appState = AppState();
