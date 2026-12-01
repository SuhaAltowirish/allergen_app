// Multilingual Food Allergen Detection - UI layer (Flutter)
//
// Screens: Login / Register, Home, Allergy Profile, Scan, Result.
// The app supports Arabic (standard + Najdi dialect) and English (RTL / LTR),
// light and dark mode, and adapts to screen size.
//
// Where the other parts connect (search for "INTEGRATION"):
//   Ghala  - Firebase (login, saved allergens), barcode scanning, product data
//   Wateen - image capture and OCR (text extraction and cleaning)
//   Manar  - allergen matching engine and alternative suggestions

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'strings.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint("START FIREBASE");

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint("FIREBASE INITIALIZED SUCCESSFULLY");

  // Saved language and theme.
  await appState.loadPreferences();

  runApp(const AllergenApp());
}

// Root widget. Rebuilds when the language or the theme changes.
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
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: appState.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 350),
          themeAnimationCurve: Curves.easeInOut,
          // Sets text direction for all screens (RTL for Arabic, LTR for English).
          builder: (context, child) => Directionality(
            textDirection:
                appState.isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
          // The splash screen opens Home (logged in) or Login.
          home: const SplashScreen(),
        );
      },
    );
  }
}
