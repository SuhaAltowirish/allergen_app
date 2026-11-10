import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OCRService {
  final ImagePicker _picker = ImagePicker();

  /// التقاط صورة من الكاميرا وقراءة النص منها
  Future<List<String>> scanAndExtractIngredients() async {
    // 1. التقاط الصورة عبر الكاميرا
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);
    if (image == null) return [];

    final inputImage = InputImage.fromFilePath(image.path);

    // 2. تشغيل القارئ الضوئي من Google ML Kit
    final textRecognizer = TextRecognizer();
    final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);

    await textRecognizer.close();

    // 3. تنظيف وتقطيع النص الناتج
    return cleanAndSplitText(recognizedText.text);
  }

  /// خوارزمية تنظيف وتقطيع النص (Text Cleaning & Split)
  List<String> cleanAndSplitText(String rawText) {
    if (rawText.isEmpty) return [];

    // تنظيف النص والإبقاء على الحروف العربية والإنجليزية والمسافات فقط
    String cleaned = rawText
        .replaceAll(RegExp(r'[^\u0600-\u06FFa-zA-Z\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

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
