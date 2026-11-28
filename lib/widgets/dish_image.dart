import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/file_helper.dart';
import '../theme/app_theme.dart';

class DishImage extends StatelessWidget {
  final Product product;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;

  const DishImage({
    super.key,
    required this.product,
    this.width,
    this.height,
    this.borderRadius = 8,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageWidget = _buildRawImage();

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        color: const Color(0xFFF8F9FA),
        child: imageWidget,
      ),
    );
  }

  Widget _buildRawImage() {
    final img = product.image.trim();
    if (img.isEmpty) {
      return _buildEmojiFallback();
    }

    // 1. Base64 Data URI or Raw Base64
    if (img.startsWith('data:image') || (img.length > 100 && !img.startsWith('http') && !img.contains('\\') && !img.contains('/'))) {
      try {
        final cleanBase64 = img.contains(',') ? img.split(',').last : img;
        final bytes = base64Decode(cleanBase64.replaceAll(RegExp(r'\s+'), ''));
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => _buildEmojiFallback(),
        );
      } catch (_) {
        return _buildEmojiFallback();
      }
    }

    // 2. HTTP/HTTPS Network URL
    if (img.startsWith('http://') || img.startsWith('https://')) {
      return Image.network(
        img,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.orange.withValues(alpha: 0.5),
              ),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _buildEmojiFallback(),
      );
    }

    // 3. Local File on Disk (Windows C:\... or Unix /...)
    if (fileExists(img) || img.contains(':\\') || img.contains(':/') || (img.startsWith('/') && !img.startsWith('/assets'))) {
      return buildPlatformFileImage(
        img,
        width: width,
        height: height,
        fit: fit,
        fallback: _buildEmojiFallback(),
      );
    }

    // 4. Local App Asset
    if (img.startsWith('assets/')) {
      return Image.asset(
        img,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _buildEmojiFallback(),
      );
    }

    // 5. Short asset name fallback
    if (img.endsWith('.jpg') || img.endsWith('.png') || img.endsWith('.webp')) {
      return Image.asset(
        'assets/$img',
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _buildEmojiFallback(),
      );
    }

    // 6. Fallback to Emoji
    return _buildEmojiFallback();
  }

  Widget _buildEmojiFallback() {
    final catFallbackUrl = _getCategoryPhotoFallback(product.category);
    if (catFallbackUrl.isNotEmpty) {
      return Image.network(
        catFallbackUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _buildTextIcon(),
      );
    }
    return _buildTextIcon();
  }

  Widget _buildTextIcon() {
    return Center(
      child: Text(
        product.emoji.isNotEmpty ? product.emoji : '🍽️',
        style: TextStyle(
          fontSize: (height != null && height! < 60) ? 22 : 40,
        ),
      ),
    );
  }

  String _getCategoryPhotoFallback(String category) {
    switch (category.trim().toLowerCase()) {
      case 'burger':
        return 'https://images.unsplash.com/photo-1550547660-d9450f859349?w=300&auto=format&fit=crop&q=80';
      case 'sandwich':
        return 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=300&auto=format&fit=crop&q=80';
      case 'pizza':
        return 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=300&auto=format&fit=crop&q=80';
      case 'shawarma':
        return 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=300&auto=format&fit=crop&q=80';
      case 'veg fried snacks':
        return 'https://images.unsplash.com/photo-1576107232684-1279f3908594?w=300&auto=format&fit=crop&q=80';
      case 'indo-chinese noodles':
        return 'https://images.unsplash.com/photo-1612927601601-6638404737ce?w=300&auto=format&fit=crop&q=80';
      case 'fried rice':
        return 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=300&auto=format&fit=crop&q=80';
      case 'manchurian style':
        return 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=300&auto=format&fit=crop&q=80';
      case 'fried chicken':
        return 'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?w=300&auto=format&fit=crop&q=80';
      case 'waffles':
      case 'pop waffle':
        return 'https://images.unsplash.com/photo-1562376552-0d160a2f238d?w=300&auto=format&fit=crop&q=80';
      case 'mocktails':
        return 'https://images.unsplash.com/photo-1551024709-8f23befc6f87?w=300&auto=format&fit=crop&q=80';
      case 'falooda':
        return 'https://images.unsplash.com/photo-1563805042-7684c019e1cb?w=300&auto=format&fit=crop&q=80';
      case 'plain scoops':
        return 'https://images.unsplash.com/photo-1501443762994-82bd5dace89a?w=300&auto=format&fit=crop&q=80';
      case 'milk shakes':
      case 'thick shakes':
        return 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=300&auto=format&fit=crop&q=80';
      default:
        return '';
    }
  }
}
