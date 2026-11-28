import 'dart:convert';

class ProductVariant {
  final String name;
  final double price;

  const ProductVariant({
    required this.name,
    required this.price,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'price': price,
    };
  }

  factory ProductVariant.fromMap(Map<String, dynamic> map) {
    return ProductVariant(
      name: map['name']?.toString().trim() ?? '',
      price: (map['price'] is num)
          ? (map['price'] as num).toDouble()
          : double.tryParse(map['price']?.toString() ?? '0') ?? 0.0,
    );
  }
}

/// Product model representing a menu item stored in Supabase & local cache.
class Product {
  static const String _variantsMarker = '__VARIANTS__:';

  final int id;
  final String name;
  final String category;
  final int? categoryId;
  final String? description;
  final double price;
  final String emoji;
  final String image;
  final bool isQuick;
  final String tag;
  final List<ProductVariant> variants;

  Product({
    required this.id,
    required this.name,
    this.category = '',
    this.categoryId,
    this.description,
    required this.price,
    this.emoji = '🍽️',
    this.image = '',
    this.isQuick = false,
    this.tag = '',
    this.variants = const [],
  });

  /// Category name getter for UI compatibility
  String get categoryName => category;

  static List<ProductVariant> parseVariants(dynamic raw) {
    if (raw == null) return const [];
    dynamic decoded = raw;
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return const [];
      try {
        decoded = jsonDecode(trimmed);
      } catch (_) {
        return const [];
      }
    }
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((m) => ProductVariant.fromMap(Map<String, dynamic>.from(m)))
        .where((v) => v.name.isNotEmpty)
        .toList();
  }

  static String encodeDescriptionWithVariants(
    String? baseDescription,
    List<ProductVariant> variants,
  ) {
    final cleanBase = (baseDescription ?? '').trim();
    if (variants.isEmpty) return cleanBase;
    final encoded = jsonEncode(variants.map((v) => v.toMap()).toList());
    return cleanBase.isEmpty ? '$_variantsMarker$encoded' : '$cleanBase\n$_variantsMarker$encoded';
  }

  /// Convert to map matching Supabase products/menu_items table
  Map<String, dynamic> toMap({bool includeId = true}) {
    final map = <String, dynamic>{
      'name': name,
      'category': category,
      'price': price,
      'emoji': emoji,
      'image': image,
      'quick': isQuick,
      'tag': tag,
      'variants': variants.map((v) => v.toMap()).toList(),
    };
    if (includeId && id > 0) {
      map['id'] = id;
    }
    if (categoryId != null) {
      map['category_id'] = categoryId;
    }
    if (description != null && description!.isNotEmpty) {
      map['description'] = description;
    }
    return map;
  }

  /// Safe map strictly matching standard Supabase products table columns
  Map<String, dynamic> toSupabaseMap({bool includeId = true}) {
    final map = <String, dynamic>{
      'name': name,
      'category': category,
      'price': price,
      'emoji': emoji,
      'image': image,
      'quick': isQuick,
      'tag': tag,
    };
    if (includeId && id > 0) {
      map['id'] = id;
    }
    return map;
  }

  /// Build Product from Supabase row or local JSON map
  factory Product.fromMap(Map<String, dynamic> map) {
    String? rawDesc = map['description']?.toString();
    List<ProductVariant> parsedVariants = parseVariants(map['variants']);

    if (rawDesc != null && rawDesc.contains(_variantsMarker)) {
      final idx = rawDesc.indexOf(_variantsMarker);
      final encodedPart = rawDesc.substring(idx + _variantsMarker.length).trim();
      final prefix = rawDesc.substring(0, idx).trim();
      if (parsedVariants.isEmpty) {
        parsedVariants = parseVariants(encodedPart);
      }
      rawDesc = prefix;
    }

    return Product(
      id: (map['id'] is num)
          ? (map['id'] as num).toInt()
          : int.tryParse(map['id']?.toString() ?? '0') ?? 0,
      name: map['name']?.toString() ?? '',
      category: map['category']?.toString() ?? map['category_name']?.toString() ?? '',
      categoryId: map['category_id'] != null
          ? (map['category_id'] is num
              ? (map['category_id'] as num).toInt()
              : int.tryParse(map['category_id'].toString()))
          : null,
      description: rawDesc,
      price: (map['price'] is num)
          ? (map['price'] as num).toDouble()
          : double.tryParse(map['price']?.toString() ?? '0') ?? 0.0,
      emoji: map['emoji']?.toString() ?? '🍽️',
      image: map['image']?.toString() ?? map['image_url']?.toString() ?? '',
      isQuick: map['quick'] == true ||
          map['quick']?.toString().toLowerCase() == 'true' ||
          map['is_quick'] == true ||
          map['is_quick']?.toString().toLowerCase() == 'true',
      tag: (map['tag']?.toString() ?? '').isNotEmpty
          ? map['tag'].toString()
          : (rawDesc?.trim().toLowerCase() == 'bestseller' ? 'Bestseller' : ''),
      variants: parsedVariants,
    );
  }

  Product copyWith({
    int? id,
    String? name,
    String? category,
    int? categoryId,
    String? description,
    double? price,
    String? emoji,
    String? image,
    bool? isQuick,
    String? tag,
    List<ProductVariant>? variants,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      price: price ?? this.price,
      emoji: emoji ?? this.emoji,
      image: image ?? this.image,
      isQuick: isQuick ?? this.isQuick,
      tag: tag ?? this.tag,
      variants: variants ?? this.variants,
    );
  }
}
