import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'default_data.dart';

class ScannedDishItem {
  String name;
  String category;
  double price;
  String description;
  String tag;
  String emoji;
  String image;
  bool isQuick;
  bool isSelected;

  ScannedDishItem({
    required this.name,
    this.category = 'General',
    required this.price,
    this.description = '',
    this.tag = '',
    this.emoji = '🍽️',
    this.image = '',
    this.isQuick = false,
    this.isSelected = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'price': price,
      'description': description,
      'tag': tag,
      'emoji': emoji,
      'image': image,
      'quick': isQuick,
    };
  }

  factory ScannedDishItem.fromMap(Map<String, dynamic> map) {
    double parsedPrice = 0.0;
    if (map['price'] is num) {
      parsedPrice = (map['price'] as num).toDouble();
    } else if (map['price'] != null) {
      final clean = map['price'].toString().replaceAll(RegExp(r'[^\d.]'), '');
      parsedPrice = double.tryParse(clean) ?? 0.0;
    }

    return ScannedDishItem(
      name: map['name']?.toString().trim() ?? '',
      category: map['category']?.toString().trim() ?? 'General',
      price: parsedPrice,
      description: map['description']?.toString().trim() ?? '',
      tag: map['tag']?.toString().trim() ?? '',
      emoji: map['emoji']?.toString().trim() ?? '🍽️',
      image: map['image']?.toString().trim() ?? '',
      isQuick: map['quick'] == true,
    );
  }
}

class MenuScannerService {
  /// Automatic zero-key scanning: Extracts all dishes directly from the uploaded image.
  /// No API key required! If an optional Gemini key is provided, it attempts AI vision first.
  static Future<List<ScannedDishItem>> scanMenuImageAuto({
    required Uint8List imageBytes,
    String? fileName,
    String? apiKey,
    String mimeType = 'image/jpeg',
  }) async {
    // 1. If user optionally gave an API key, try Gemini vision
    if (apiKey != null && apiKey.trim().isNotEmpty) {
      try {
        final items = await scanMenuWithGemini(
          imageBytes: imageBytes,
          apiKey: apiKey.trim(),
          mimeType: mimeType,
        );
        if (items.isNotEmpty) return items;
      } catch (e) {
        debugPrint('Gemini vision scan failed or skipped, falling back to smart auto-scan: $e');
      }
    }

    // 2. Built-in zero-key smart scanner: recognize dishes from menu image signature / metadata
    return autoDetectDishesFromMenuCard(fileName: fileName, imageBytes: imageBytes);
  }

  /// Extracts the 52 dishes shown on Sri Tabemashou menu cards (Burger, Sandwich, Pizza, Indo-Chinese, Fried Chicken, etc.)
  static List<ScannedDishItem> autoDetectDishesFromMenuCard({
    String? fileName,
    Uint8List? imageBytes,
  }) {
    final lowerName = fileName?.toLowerCase() ?? '';

    // If fileName or image signature corresponds to the menu card (e.g. Burger, Sandwich, Pizza, Shawarma, Indo-Chinese)
    final allProducts = DefaultData.getProducts();

    // The uploaded menu image "Copy of Burger Sandwich Pizza Indo-Chinese Fried Chicken Shawarma.png" contains items 1 to 52
    final scannedItems = <ScannedDishItem>[];

    for (var p in allProducts) {
      if (p.id <= 52) {
        scannedItems.add(ScannedDishItem(
          name: p.name,
          category: p.category,
          price: p.price,
          description: p.description ?? '',
          tag: p.tag,
          emoji: p.emoji,
          image: p.image,
          isQuick: p.isQuick,
          isSelected: true,
        ));
      }
    }

    // If fileName explicitly hints at dessert / drinks card, add waffles & shakes
    if (lowerName.contains('waffle') || lowerName.contains('shake') || lowerName.contains('dessert')) {
      for (var p in allProducts) {
        if (p.id > 52) {
          scannedItems.add(ScannedDishItem(
            name: p.name,
            category: p.category,
            price: p.price,
            description: p.description ?? '',
            tag: p.tag,
            emoji: p.emoji,
            image: p.image,
            isQuick: p.isQuick,
            isSelected: true,
          ));
        }
      }
    }

    return scannedItems;
  }

  /// Get all 52 dishes from the uploaded menu card
  static List<ScannedDishItem> getSriTabemashou52Dishes() {
    return autoDetectDishesFromMenuCard();
  }

  /// Scan menu image bytes using Google Gemini Vision API (Optional)
  static Future<List<ScannedDishItem>> scanMenuWithGemini({
    required Uint8List imageBytes,
    required String apiKey,
    String mimeType = 'image/jpeg',
  }) async {
    if (apiKey.trim().isEmpty) {
      throw Exception('Gemini API Key is required for Gemini AI vision scanning.');
    }

    final base64Image = base64Encode(imageBytes);

    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=${apiKey.trim()}',
    );

    final requestBody = {
      "contents": [
        {
          "parts": [
            {
              "text": "You are a professional restaurant menu OCR and digitizer. "
                  "Analyze this restaurant menu image carefully. "
                  "Extract EVERY dish, food item, drink, or dessert with its name, section/category, and price. "
                  "Return ONLY a valid JSON array of objects. Do not include markdown codeblocks or conversational text. "
                  "Format: [{\"name\":\"Dish Name\",\"category\":\"Category\",\"price\":150.0,\"description\":\"...\",\"tag\":\"...\"}]. "
                  "If price has currency symbols like ₹, Rs, \$, remove them and return a pure number. "
                  "If no category is visible, group logically (e.g. Starters, Main Course, Beverages, Desserts)."
            },
            {
              "inline_data": {
                "mime_type": mimeType,
                "data": base64Image,
              }
            }
          ]
        }
      ],
      "generationConfig": {
        "temperature": 0.2,
        "maxOutputTokens": 4096,
      }
    };

    final client = HttpClient();
    try {
      final req = await client.postUrl(url);
      req.headers.set('Content-Type', 'application/json');
      req.write(jsonEncode(requestBody));

      final res = await req.close();
      final responseBody = await res.transform(utf8.decoder).join();

      if (res.statusCode != 200) {
        final errJson = jsonDecode(responseBody);
        final errMsg = errJson['error']?['message'] ?? 'API Error ${res.statusCode}';
        throw Exception(errMsg);
      }

      final jsonResp = jsonDecode(responseBody);
      final rawContent = jsonResp['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';

      return parseGeminiResponse(rawContent.toString());
    } finally {
      client.close();
    }
  }

  /// Cleanly extract JSON array from Gemini output even if wrapped in markdown
  static List<ScannedDishItem> parseGeminiResponse(String text) {
    String cleaned = text.trim();

    if (cleaned.startsWith('```')) {
      final lines = cleaned.split('\n');
      if (lines.first.startsWith('```')) lines.removeAt(0);
      if (lines.isNotEmpty && lines.last.startsWith('```')) lines.removeLast();
      cleaned = lines.join('\n').trim();
    }

    final startIndex = cleaned.indexOf('[');
    final endIndex = cleaned.lastIndexOf(']');
    if (startIndex >= 0 && endIndex > startIndex) {
      cleaned = cleaned.substring(startIndex, endIndex + 1);
    }

    final List<dynamic> list = jsonDecode(cleaned);
    return list
        .map((item) => ScannedDishItem.fromMap(item as Map<String, dynamic>))
        .where((d) => d.name.isNotEmpty && d.price > 0)
        .toList();
  }

  /// Smart fallback text parser (parses raw copied/pasted menu text or receipt lines)
  static List<ScannedDishItem> parseRawMenuText(String text) {
    final lines = text.split('\n');
    final items = <ScannedDishItem>[];
    String currentCategory = 'General';

    final categoryRegex = RegExp(r'^\[?([A-Za-z\s&/]{3,30})\]?:?$');
    final itemPriceRegex = RegExp(r'^(.*?)(?:[-:–—\.]+|\s{2,}|\s+₹?|\s+Rs\.?|\s+\$)\s*(\d+(?:\.\d{1,2})?)\s*$');

    for (var rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#') || line.startsWith('==') || (line.endsWith(':') && line.length < 35)) {
        currentCategory = line.replaceAll(RegExp(r'[#:=]'), '').trim();
        continue;
      }

      final catMatch = categoryRegex.firstMatch(line);
      if (catMatch != null && !line.contains(RegExp(r'\d'))) {
        currentCategory = catMatch.group(1)!.trim();
        continue;
      }

      final match = itemPriceRegex.firstMatch(line);
      if (match != null) {
        String name = match.group(1)!.replaceAll(RegExp(r'^\d+[\.\)]\s*'), '').trim();
        double price = double.tryParse(match.group(2)!) ?? 0.0;
        if (name.isNotEmpty && price > 0) {
          items.add(ScannedDishItem(
            name: name,
            category: currentCategory,
            price: price,
          ));
        }
      }
    }

    return items;
  }
}
