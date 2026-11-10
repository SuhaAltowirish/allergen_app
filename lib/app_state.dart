import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
          List<dynamic> list = data['allergens'];
          allergens = Set<String>.from(list);
        }

        notifyListeners();
      }
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  // INTEGRATION (Ghala): دالة عامة لحفظ الحساسيات في Firebase مباشرة من الـ AppState
  Future<void> saveAllergensToFirebase(Set<String> newAllergens) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'allergens': newAllergens.toList()},
      );

      allergens = newAllergens;
      notifyListeners();
    } catch (e) {
      print('Error saving allergens: $e');
      rethrow;
    }
  }
}

final appState = AppState();
