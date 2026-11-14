import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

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

  // The camera controller exists only in barcode mode.
  MobileScannerController? _controller;

  // Ingredients extracted from the label (OCR mode).
  List<String> _ingredients = [];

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
    super.dispose();
  }

  // Small helper: Arabic text when the layout is RTL, English otherwise.
  String _t(String ar, String en) =>
      Directionality.of(context) == TextDirection.rtl ? ar : en;

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
        _snack(_t('ما لقيت باركود في الصورة', 'No barcode found in the image'));
        return;
      }

      await _findProduct(barcode);
    } catch (e) {
      _snack(_t('تعذر قراءة الصورة', 'Could not read the image'));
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

        _snack('Product not found');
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
        _barcodeFound = false; // allow scanning again
      });

      _snack('Product found successfully');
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
  // The cleaned ingredients list ends up in [_ingredients].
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

      // INTEGRATION (Manar): send [list] and the user's allergens to the
      // matching engine, then call ScanScreen.openResult(context, result).
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      _snack(source == ImageSource.camera
          ? _t('الكاميرا غير متوفرة أو الإذن مرفوض، جرّبي اختيار صورة من المعرض',
              'Camera unavailable or permission denied. Try picking from the gallery')
          : _t('تعذر قراءة النص من الصورة', 'Could not read text from the image'));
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
              denied
                  ? _t('إذن الكاميرا مرفوض. فعّليه من إعدادات الجهاز.',
                      'Camera permission denied. Enable it in device settings.')
                  : _t('الكاميرا غير متوفرة (قد تكونين على محاكي).',
                      'Camera unavailable (you may be on an emulator).'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _scanBarcodeFromGallery,
              icon: const Icon(Icons.photo_library_rounded),
              label: Text(_t('اختيار صورة باركود', 'Pick a barcode image')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ocrBody() {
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
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      _isLoading ? null : () => _runOcr(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: Text(_t('تصوير', 'Camera')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      _isLoading ? null : () => _runOcr(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(_t('من المعرض', 'Gallery')),
                ),
              ),
            ],
          ),
          if (_isLoading) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
          if (!_isLoading && _ingredients.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              _t('المكونات المقروءة', 'Detected ingredients'),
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
        MobileScanner(
          controller: _controller,
          onDetect: _onDetect,
          errorBuilder: (context, error, child) => _cameraError(error),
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
              _roundButton(Icons.flash_on_rounded, () => _controller?.toggleTorch()),
              const SizedBox(height: 10),
              _roundButton(Icons.photo_library_rounded, _scanBarcodeFromGallery),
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
    if (widget.ocrMode) {
      return Scaffold(
        appBar: gradAppBar(tr('scanLabel')),
        body: _ocrBody(),
      );
    }

    return Scaffold(
      appBar: gradAppBar(tr('scanBarcode')),
      body: _barcodeBody(),
    );
  }
}