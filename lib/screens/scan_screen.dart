import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../allrge_detect/data/allergen_rules.dart';
import '../allrge_detect/services/allergy_engine.dart';
import '../app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../models.dart';
import '../ocr_service.dart';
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

  final ImagePicker _picker = ImagePicker();
  final OCRService _ocr = OCRService();
  final AllergyEngine _engine = AllergyEngine();

  // The camera controller exists only in barcode mode.
  MobileScannerController? _controller;

  // Ingredients extracted from the label (OCR mode).
  List<String> _ingredients = [];

  // Product category chosen by the user (OCR / typing mode).
  String? _category;

  // Ingredients typed by the user.
  final TextEditingController _textCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (!widget.ocrMode) {
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        facing: CameraFacing.back,
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // Sends the ingredients and the user's allergens to the matching engine,
  // then opens the result screen. Returns false if nothing was opened.
  // For products from the database, safe alternatives come from the same
  // category in Firebase.
  Future<bool> _analyzeAndOpen({
    required String productName,
    required List<String> ingredients,
    String? category,
    List<String> categoryFields = const ['category', 'Category'],
    String? barcode,
  }) async {
    if (appState.allergens.isEmpty) {
      _snack(tr('noAllergens'));
      return false;
    }

    var result = _engine.analyzeToScanResultUI(
      productName: productName,
      ingredients: ingredients,
      userAllergens: appState.allergens,
    );

    if (result.status != SafetyStatus.safe) {
      // Alternatives come only from real products of the same category.
      // No category -> no alternatives (nothing unrelated is suggested).
      final alts = (category == null || category.isEmpty)
          ? <String>[]
          : await _findAlternatives(categoryFields, category, barcode);

      result = ScanResultUI(
        productName: result.productName,
        status: result.status,
        matchedAllergens: result.matchedAllergens,
        explanation: result.explanation,
        alternativeProducts: alts,
      );
    }

    if (!mounted) return false;

    ScanScreen.openResult(context, result);
    return true;
  }

  // Up to 3 products from the same category that are safe for the user.
  // Products without a known ingredients list are never suggested.
  Future<List<String>> _findAlternatives(
    List<String> categoryFields,
    String category,
    String? excludeBarcode,
  ) async {
    try {
      // The field can be written "category" or "Category".
      final docs = <String, Map<String, dynamic>>{};

      for (final field in categoryFields) {
        final snap = await FirebaseFirestore.instance
            .collection('products')
            .where(field, isEqualTo: category)
            .limit(40)
            .get();

        for (final d in snap.docs) {
          docs[d.id] = d.data();
        }
      }

      final out = <String>[];

      for (final e in docs.entries) {
        final p = e.value;

        if (excludeBarcode != null &&
            p['barcode_id']?.toString() == excludeBarcode) {
          continue;
        }

        final ing = p['ingredients'] ?? p['Ingredients'];
        if (ing is! List || ing.isEmpty) continue;

        final safe = _engine.isSafeFor(
          ingredients: ing.map((x) => x.toString()).toList(),
          userAllergens: appState.allergens,
        );
        if (!safe) continue;

        out.add(_productName(p, e.key));
        if (out.length == 3) break;
      }

      return out;
    } catch (e) {
      debugPrint('Alternatives error: $e');
      return [];
    }
  }

  // Finds the product name in the Firebase document.
  String _productName(Map<String, dynamic> product, String barcode) {
    final keys = appState.isArabic
        ? [
            'name_ar',
            'Product name',
            'product_name',
            'name',
            'Name',
            'name_en',
          ]
        : [
            'name_en',
            'Product name',
            'product_name',
            'name',
            'Name',
            'name_ar',
          ];

    for (final k in keys) {
      final v = product[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return barcode;
  }

  // Opens the OCR screen, which also has a box to type the ingredients.
  void _openManualEntry() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ScanScreen(ocrMode: true)),
    );
  }

  // Analyzes the ingredients typed by the user (Arabic or English).
  void _analyzeTyped() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) {
      _snack(tr('required'));
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _ingredients = splitIngredientPhrases(text));

    _analyzeAndOpen(
      productName: tr('typedProduct'),
      ingredients: [text],
      category: _category,
    );
  }

  // Lets the user type the barcode number when the camera does not work.
  Future<void> _askBarcode() async {
    final ctrl = TextEditingController();

    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('typeBarcode')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(hintText: tr('barcodeHint')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(tr('analyze')),
          ),
        ],
      ),
    );

    if (!mounted || code == null || code.isEmpty) return;
    await _findProduct(code);
  }

  // ---------------------------------------------------------------------------
  // Barcode mode
  // ---------------------------------------------------------------------------

  void _onDetect(BarcodeCapture capture) {
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final barcode = barcodes.first.rawValue;
    if (barcode == null || barcode.isEmpty) return;

    _findProduct(barcode);
  }

  // Fallback for emulators / devices without a working camera:
  // pick an image that contains a barcode from the gallery.
  Future<void> _scanBarcodeFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      final capture = await _controller?.analyzeImage(image.path);
      final barcode = (capture != null && capture.barcodes.isNotEmpty)
          ? capture.barcodes.first.rawValue
          : null;

      if (barcode == null || barcode.isEmpty) {
        _snack(tr('noBarcodeImg'));
        return;
      }

      await _findProduct(barcode);
    } catch (e) {
      _snack(tr('imgReadFail'));
    }
  }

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

        // Offer to type the ingredients by hand.
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(tr('productNotFound')),
            action: SnackBarAction(
              label: tr('typeIngredients'),
              onPressed: _openManualEntry,
            ),
          ));
        return;
      }

      // Product was found.
      final product = query.docs.first.data();

      // Get the ingredients list from Firebase.
      final ingredients = product['ingredients'] ?? product['Ingredients'];

      // If the product has no ingredients, open the OCR screen.
      if (ingredients == null || (ingredients is List && ingredients.isEmpty)) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ScanScreen(ocrMode: true)),
        );

        return;
      }

      // Ingredients were found.
      // INTEGRATION (Manar): send the ingredients and the user's allergens
      // to the matching engine and open the result screen.
      final list = ingredients is List
          ? ingredients.map((e) => e.toString()).toList()
          : [ingredients.toString()];

      // The category field can be written "Category" or "category".
      final categoryField =
          product.containsKey('Category') ? 'Category' : 'category';

      await _analyzeAndOpen(
        productName: _productName(product, barcode),
        ingredients: list,
        categoryFields: [categoryField],
        category: product[categoryField]?.toString(),
        barcode: barcode,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _barcodeFound = false; // allow scanning again after the result
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _barcodeFound = false;
      });

      _snack('Error: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // OCR mode
  // ---------------------------------------------------------------------------

  // INTEGRATION (Wateen): camera capture + Google ML Kit text recognition.
  Future<void> _runOcr(ImageSource source) async {
    setState(() {
      _isLoading = true;
      _ingredients = [];
    });

    try {
      final list = await _ocr.scanAndExtractIngredients(source: source);
      if (!mounted) return;

      setState(() {
        _ingredients = list;
        _isLoading = false;
      });

      if (list.isEmpty) {
        _snack(tr('ocrEmpty'));
        return;
      }

      // INTEGRATION (Manar): matching engine + result screen.
      _analyzeAndOpen(
        productName: tr('scannedProduct'),
        ingredients: list,
        category: _category,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      _snack(source == ImageSource.camera ? tr('camFailOcr') : tr('ocrFail'));
    }
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  Widget _cameraError(MobileScannerException error) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;

    return Container(
      color: Colors.black,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_rounded,
                color: Colors.white70, size: 56),
            const SizedBox(height: 12),
            Text(
              denied ? tr('camDenied') : tr('camUnavailable'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _scanBarcodeFromGallery,
              icon: const Icon(Icons.photo_library_rounded),
              label: Text(tr('pickBarcodeImg')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ocrBody(BuildContext context) {
    return ResponsiveBody(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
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
          const SizedBox(height: 18),
          Text(
            tr('productType'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            tr('productTypeHint'),
            style: TextStyle(fontSize: 12, color: context.textSub),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kProductCategories.map((c) {
              final on = _category == c;
              return ChoiceChip(
                label: Text(tr('cat_$c')),
                selected: on,
                selectedColor: context.selectedBg,
                checkmarkColor: context.accent,
                labelStyle: TextStyle(
                  color: on ? context.accent : null,
                  fontWeight: on ? FontWeight.bold : FontWeight.normal,
                ),
                side: BorderSide(color: on ? context.accent : context.borderCol),
                onSelected: (v) => setState(() => _category = v ? c : null),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed:
                      _isLoading ? null : () => _runOcr(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: Text(tr('camera')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      _isLoading ? null : () => _runOcr(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(tr('gallery')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            tr('orType'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _textCtrl,
            minLines: 3,
            maxLines: 6,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText: tr('typeHint'),
              filled: true,
              fillColor: context.cardBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isLoading ? null : _analyzeTyped,
              icon: const Icon(Icons.fact_check_rounded),
              label: Text(tr('analyze')),
            ),
          ),
          if (_isLoading) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
          if (!_isLoading && _ingredients.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              tr('detectedIng'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _ingredients.map((w) => Chip(label: Text(w))).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _barcodeBody() {
    return Stack(
      children: [
        // INTEGRATION (Ghala): Scan the barcode using mobile_scanner.
        // After reading it, search for the product in Firebase.
        // If it has no ingredients, open this screen again with ocrMode: true.
        Positioned.fill(
          child: MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) => _cameraError(error),
          ),
        ),

        // Scanner frame.
        Center(
          child: IgnorePointer(
            child: Container(
              width: 280,
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(color: kTealLight, width: 3),
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),

        // Torch and gallery shortcuts.
        Positioned(
          top: 12,
          right: 12,
          child: Column(
            children: [
              _roundButton(
                  Icons.flash_on_rounded, () => _controller?.toggleTorch()),
              const SizedBox(height: 10),
              _roundButton(
                  Icons.photo_library_rounded, _scanBarcodeFromGallery),
            ],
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
          bottom: 96,
          left: 20,
          right: 20,
          child: Text(
            tr('cameraHint'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),

        // Manual options when scanning is not possible.
        Positioned(
          bottom: 24,
          left: 16,
          right: 16,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.black45,
                    side: const BorderSide(color: Colors.white70),
                  ),
                  onPressed: _askBarcode,
                  icon: const Icon(Icons.pin_outlined, size: 18),
                  label: Text(tr('typeBarcode'),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _openManualEntry,
                  icon: const Icon(Icons.edit_note_rounded, size: 20),
                  label: Text(tr('typeIngredients'),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppStateBuilder(
      builder: (context) {
        if (widget.ocrMode) {
          return Scaffold(
            appBar: gradAppBar(tr('scanLabel')),
            body: _ocrBody(context),
          );
        }

        return Scaffold(
          appBar: gradAppBar(tr('scanBarcode')),
          body: _barcodeBody(),
        );
      },
    );
  }
}
