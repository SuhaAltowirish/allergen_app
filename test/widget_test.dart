import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:allergen_app/app_state.dart';
import 'package:allergen_app/models.dart';
import 'package:allergen_app/screens/result_screen.dart';
import 'package:allergen_app/theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appState.lang = AppLang.english;
  });

  const unsafeResult = ScanResultUI(
    productName: 'Chocolate bar',
    status: SafetyStatus.unsafe,
    matchedAllergens: ['milk'],
    explanation: 'Detected whey in the ingredients.',
    alternativeProducts: ['Oat Milk'],
  );

  testWidgets('result screen shows the unsafe result (light)', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: const ResultScreen(result: unsafeResult),
    ));

    expect(find.text('Unsafe'), findsOneWidget);
    expect(find.text('Chocolate bar'), findsOneWidget);
    expect(find.text('Oat Milk'), findsOneWidget);
  });

  testWidgets('result screen builds in dark mode', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.dark,
      home: const ResultScreen(result: unsafeResult),
    ));

    expect(find.text('Unsafe'), findsOneWidget);
  });

  test('old / unknown allergen keys are cleaned', () {
    appState.setAllergens({'Milk', 'Egg', 'milk', 'nuts', 'a_weird', 'Tree Nuts'});
    expect(appState.allergens, {'milk', 'egg', 'nuts'});
  });
}
