import 'package:flutter/material.dart';
import '../strings.dart';
import '../theme.dart';
import '../models.dart';
import '../widgets.dart';
import 'result_screen.dart';

// Screen 4: Scan screen (barcode or ingredients label). UI only for now.
class ScanScreen extends StatelessWidget {
  final bool ocrMode;
  const ScanScreen({super.key, this.ocrMode = false});

  // Opens the result screen. Called after the analysis is finished.
  static void openResult(BuildContext context, ScanResultUI result) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResultScreen(result: result)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: gradAppBar(ocrMode ? tr('scanLabel') : tr('scanBarcode')),
      body: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // INTEGRATION (Ghala): replace this box with the camera barcode
            // scanner (ZXing / mobile_scanner). After a barcode is read, get
            // the product from Firebase. If it has no ingredients, open this
            // screen again with ocrMode: true.
            //
            // INTEGRATION (Wateen): when ocrMode is true, replace this box with
            // the camera capture and Google ML Kit text recognition, then
            // clean and split the text into an ingredients list.
            //
            // INTEGRATION (Manar): send the ingredients list and
            // appState.allergens to the matching engine, build a ScanResultUI
            // from its output, then call ScanScreen.openResult(context, result).
            ElevatedButton(
  onPressed: () {

    final ingredients = [
      "Sugar",
      "Whey",
      "Soy Lecithin",
    ];

    final userAllergens = [
      "Milk",
      "Soy",
    ];

    final detected = AllergyEngine().detectAllergens(
      ingredients: ingredients,
      userAllergens: userAllergens,
    );

    final mayContain =
        MayContainService().hasMayContain(
      ingredients,
    );

    final status =
        StatusService().determineStatus(
      detectedAllergens: detected,
      mayContain: mayContain,
    );

    final recommendations =
        RecommendationService()
            .getRecommendations(
      detected,
    );

    final result = ScanResultUI(
      productName: "Test Product",
      status: status,
      matchedAllergens: detected,
      explanation: detected.isNotEmpty
          ? "Contains allergens selected by the user."
          : mayContain
              ? "May contain allergen traces."
              : "No allergens detected.",
      alternativeProducts: recommendations,
    );

    ScanScreen.openResult(
      context,
      result,
    );
  },
  child: const Text("Test Analysis"),
),
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kNavy, kTealDark],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                        ocrMode
                            ? Icons.document_scanner_rounded
                            : Icons.qr_code_scanner,
                        size: 64,
                        color: kTealLight),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        ocrMode ? tr('scanLabelSub') : tr('cameraHint'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
