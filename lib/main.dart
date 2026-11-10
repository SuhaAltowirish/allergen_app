// Multilingual Food Allergen Detection - UI layer (Flutter)
//
// Screens: Login / Register, Home, Allergy Profile, Scan, Result.
// The app supports Arabic and English (RTL / LTR) and adapts to screen size.
//
// Where the other parts connect (search for "INTEGRATION"):
//   Ghala  - Firebase (login, saved allergens), barcode scanning, product data
//   Wateen - image capture and OCR (text extraction and cleaning)
//   Manar  - allergen matching engine and alternative suggestions

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'strings.dart';
import 'theme.dart';
import 'screens/auth_screen.dart';

import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint("START FIREBASE");

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint("FIREBASE INITIALIZED SUCCESSFULLY");

  runApp(const AllergenApp());
}

// Root widget. Rebuilds when the language changes.
class AllergenApp extends StatelessWidget {
  const AllergenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: tr('app'),
          locale: Locale(appState.isArabic ? 'ar' : 'en'),
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
            scaffoldBackgroundColor: kBg,
            appBarTheme: const AppBarTheme(
              backgroundColor: kPrimary,
              foregroundColor: Colors.white,
            ),
          ),
          // Sets text direction for all screens (RTL for Arabic, LTR for English).
          builder: (context, child) => Directionality(
            textDirection: appState.isArabic
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: child!,
          ),
          home: const AuthScreen(),
        );
      },
    );
  }
}
