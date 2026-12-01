import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'allrge_detect/data/allergen_rules.dart';
import 'models.dart';

// The three text modes of the app.
enum AppLang { arabic, najdi, english }

// Keeps the language, theme, the user name and the selected allergens in memory.
// INTEGRATION (Ghala): load and save the user and the allergens in Firebase.
class AppState extends ChangeNotifier {
  AppLang lang = AppLang.arabic;
  ThemeMode themeMode = ThemeMode.light;
  String userName = '';
  Set<String> allergens = {};

  AppLang _lastArabic = AppLang.arabic;

  // Arabic (standard or Najdi) -> RTL.
  bool get isArabic => lang != AppLang.english;
  set isArabic(bool value) =>
      setLang(value ? _lastArabic : AppLang.english);

  bool get isNajdi => lang == AppLang.najdi;

  void setLang(AppLang l) {
    lang = l;
    if (l != AppLang.english) _lastArabic = l;
    notifyListeners();
    _savePreferences();
  }

  // Switches between Arabic and English (keeps the last Arabic style).
  void toggleLang() {
    setLang(lang == AppLang.english ? _lastArabic : AppLang.english);
  }

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    notifyListeners();
    _savePreferences();
  }

  // Switches between dark and light.
  void toggleTheme({required bool currentlyDark}) {
    setThemeMode(currentlyDark ? ThemeMode.light : ThemeMode.dark);
  }

  void setUser(String n) {
    userName = n;
    notifyListeners();
  }

  // Keeps only the keys the app knows. Old data such as "Milk" / "Tree Nuts"
  // is converted to "milk" / "nuts".
  Set<String> _clean(Iterable<String> s) => s
      .map(canonicalAllergenKey)
      .where(kAllergenIcons.containsKey)
      .toSet();

  void setAllergens(Set<String> s) {
    allergens = _clean(s);
    notifyListeners();
  }

  // Loads the saved language and theme. Called once before runApp.
  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final l = prefs.getString('lang');
      final t = prefs.getString('theme');

      for (final v in AppLang.values) {
        if (v.name == l) {
          lang = v;
          if (v != AppLang.english) _lastArabic = v;
        }
      }
      for (final v in ThemeMode.values) {
        if (v.name == t) themeMode = v;
      }
    } catch (e) {
      debugPrint('Error loading preferences: $e');
    }
  }

  Future<void> _savePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lang', lang.name);
      await prefs.setString('theme', themeMode.name);
    } catch (e) {
      debugPrint('Error saving preferences: $e');
    }
  }

  // INTEGRATION (Ghala): دالة عامة لجلب بيانات المستخدم والحساسيات من Firebase عند الحاجة
  Future<void> loadUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;

        // جلب الاسم
        if (data.containsKey('name')) {
          userName = data['name'] ?? '';
        }

        // جلب الحساسيات
        if (data.containsKey('allergens') && data['allergens'] != null) {
          final raw = Set<String>.from(data['allergens'] as List);
          allergens = _clean(raw);

          // Fix old keys in Firebase too.
          if (raw.length != allergens.length || !raw.containsAll(allergens)) {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .set({'allergens': allergens.toList()}, SetOptions(merge: true));
          }
        }

        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  // INTEGRATION (Ghala): دالة عامة لحفظ الحساسيات في Firebase مباشرة من الـ AppState
  Future<void> saveAllergensToFirebase(Set<String> newAllergens) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {'allergens': newAllergens.toList()},
        SetOptions(merge: true),
      );

      allergens = _clean(newAllergens);
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving allergens: $e');
      rethrow;
    }
  }
}

final appState = AppState();
