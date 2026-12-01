import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'allrge_detect/data/allergen_rules.dart';

class OCRService {
  final ImagePicker _picker = ImagePicker();

  /// التقاط صورة (كاميرا أو معرض) وقراءة المكونات منها
  Future<List<String>> scanAndExtractIngredients({
    ImageSource source = ImageSource.camera,
  }) async {
    // 1. اختيار الصورة
    final XFile? image = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2000,
    );
    if (image == null) return [];

    return extractFromFile(image.path);
  }

  /// قراءة المكونات من ملف صورة. تُرجع عبارات كاملة مثل "almond milk"
  /// (وليس كلمات منفصلة) حتى يفرّق المحرك بين الحليب والحليب النباتي.
  Future<List<String>> extractFromFile(String path) async {
    final inputImage = InputImage.fromFilePath(path);

    // 2. تشغيل القارئ الضوئي من Google ML Kit
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final RecognizedText recognizedText =
          await textRecognizer.processImage(inputImage);

      // 3. تنظيف وتقطيع النص الناتج إلى مكونات
      return splitIngredientPhrases(recognizedText.text);
    } finally {
      await textRecognizer.close();
    }
  }

  /// خوارزمية تنظيف وتقطيع النص إلى كلمات (Text Cleaning & Split)
  List<String> cleanAndSplitText(String rawText) {
    if (rawText.isEmpty) return [];

    // تنظيف النص والإبقاء على الحروف العربية والإنجليزية والمسافات فقط
    String cleaned = rawText
        .replaceAll(RegExp(r'[^\u0600-\u06FFa-zA-Z\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleaned.isEmpty) return [];

    // تقطيع النص إلى قائمة كلمات
    List<String> rawWords = cleaned.split(' ');

    // استبعاد الكلمات القليلة جداً أو المكررة
    return rawWords
        .where((word) => word.trim().length > 1)
        .map((word) => word.toLowerCase())
        .toSet()
        .toList();
  }
}
