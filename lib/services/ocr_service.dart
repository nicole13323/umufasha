import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Reads text from a photo, on the phone (free, works offline).
class OcrService {
  final TextRecognizer _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<String> read(String imagePath) async {
    final result = await _recognizer.processImage(InputImage.fromFilePath(imagePath));
    return result.text.trim();
  }

  void dispose() => _recognizer.close();
}
