import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../strings.dart';
import '../theme.dart';
import '../models.dart';
import '../widgets.dart';
import 'result_screen.dart';

// Screen 4: Scan screen (barcode or ingredients label).
class ScanScreen extends StatefulWidget {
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
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _isLoading = false;
  bool _barcodeFound = false;

  // INTEGRATION (Ghala): Read the barcode and search for the product in Firebase.
  Future<void> _findProduct(String barcode) async {
    if (_barcodeFound) return;

    setState(() {
      _barcodeFound = true;
      _isLoading = true;
    });

    try {
      // Search for the barcode in the products collection.
      final query = await FirebaseFirestore.instance
          .collection('products')
          .where('barcode_id', isEqualTo: barcode)
          .limit(1)
          .get();

      if (!mounted) return;

      // Product was not found.
      if (query.docs.isEmpty) {
        setState(() {
          _isLoading = false;
          _barcodeFound = false;
        });

        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Product not found')));

        return;
      }

      // Product was found.
      final product = query.docs.first.data();

      // Get the ingredients list from Firebase.
      final ingredients = product['Ingredients'];

      // If the product has no ingredients, open the OCR screen.
      if (ingredients == null || (ingredients is List && ingredients.isEmpty)) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ScanScreen(ocrMode: true)),
        );

        return;
      }

      // Ingredients were found.
      // INTEGRATION (Manar): Send the ingredients list and the user's allergens
      // to the matching engine, then create a ScanResultUI and call
      // ScanScreen.openResult(context, result).

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product found successfully')),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _barcodeFound = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // OCR mode is for scanning the ingredients label.
    if (widget.ocrMode) {
      return Scaffold(
        appBar: gradAppBar(tr('scanLabel')),
        body: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // INTEGRATION (Wateen): Replace this box with camera capture
              // and Google ML Kit text recognition. Then clean and split
              // the extracted text into an ingredients list.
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
                      const Icon(
                        Icons.document_scanner_rounded,
                        size: 64,
                        color: kTealLight,
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          tr('scanLabelSub'),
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

    // Barcode scanner.
    return Scaffold(
      appBar: gradAppBar(tr('scanBarcode')),
      body: Stack(
        children: [
          // INTEGRATION (Ghala): Scan the barcode using mobile_scanner.
          // After reading it, search for the product in Firebase.
          // If it has no ingredients, open this screen again with ocrMode: true.
          MobileScanner(
            onDetect: (capture) {
              final barcodes = capture.barcodes;

              if (barcodes.isEmpty) return;

              final barcode = barcodes.first.rawValue;

              if (barcode == null || barcode.isEmpty) {
                return;
              }

              _findProduct(barcode);
            },
          ),

          // Scanner frame.
          Center(
            child: Container(
              width: 280,
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(color: kTealLight, width: 3),
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),

          // Loading indicator.
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator()),
            ),

          // Camera hint.
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: Text(
              tr('cameraHint'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
