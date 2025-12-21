import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';

class AIService {
  // .env dosyasından API anahtarını al
  static String get _apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';
  
  late final GenerativeModel _model;

  AIService() {
    _model = GenerativeModel(
      model: 'gemini-pro',
      apiKey: _apiKey,
    );
  }

  Future<Map<String, dynamic>?> parseTransactionFromText(String text) async {
    final prompt = '''
      Aşağıdaki metinden harcama veya gelir bilgilerini JSON formatında çıkar.
      
      Metin: "$text"
      
      Çıktı formatı (JSON):
      {
        "title": "Kısa başlık (örn: Starbucks Kahve)",
        "amount": 120.0 (Sadece sayı),
        "isExpense": true (Harcama ise true, gelir ise false),
        "category": "Kategori adı (örn: Yeme-İçme, Ulaşım, Market, Diğer)"
      }
      
      Sadece saf JSON döndür. Markdown yok, yorum yok.
    ''';

    try {
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      
      if (response.text == null) return null;

      // Temizle (Bazen ```json ... ``` dönebilir)
      String cleanJson = response.text!.replaceAll('```json', '').replaceAll('```', '').trim();
      
      return jsonDecode(cleanJson);
    } catch (e) {
      debugPrint("AI Yapay Zeka Hatası: $e");
      return null;
    }
  }
}
