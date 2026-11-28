import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/file_helper.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class PickedStockImage {
  final Uint8List? bytes;
  final String? fileName;
  final String? filePath;

  const PickedStockImage({
    this.bytes,
    this.fileName,
    this.filePath,
  });
}

Future<PickedStockImage?> pickStockImageFile() async {
  FilePickerResult? result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'],
    withData: true,
  );
  result ??= await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
  if (result == null || result.files.isEmpty) return null;

  final file = result.files.first;
  Uint8List? bytes = file.bytes;
  String? safePath;
  if (!kIsWeb) {
    try {
      safePath = file.path;
    } catch (_) {}
    if (bytes == null && safePath != null && safePath.isNotEmpty) {
      bytes = await readFileBytes(safePath);
    }
  }
  return PickedStockImage(
    bytes: bytes,
    fileName: file.name,
    filePath: safePath,
  );
}

Future<String> resolveAndUploadStockImage(
  SupabaseService service, {
  PickedStockImage? picked,
  String urlInput = '',
  String fallbackName = 'stock_item.jpg',
}) async {
  final trimmedUrl = urlInput.trim();
  if (picked == null) return trimmedUrl;

  if (picked.bytes != null) {
    final uploaded = await service.uploadProductImage(
      picked.bytes!,
      picked.fileName ?? fallbackName,
      localFilePath: picked.filePath,
    );
    if (uploaded.isNotEmpty) return uploaded;
    return picked.filePath ?? '';
  }

  if (!kIsWeb && picked.filePath != null && picked.filePath!.isNotEmpty) {
    final bytes = await readFileBytes(picked.filePath);
    if (bytes != null) {
      final uploaded = await service.uploadProductImage(
        bytes,
        picked.fileName ?? fallbackName,
        localFilePath: picked.filePath,
      );
      if (uploaded.isNotEmpty) return uploaded;
    }
    return picked.filePath!;
  }

  return trimmedUrl;
}

class StockImage extends StatelessWidget {
  final String imageUrl;
  final String itemName;
  final double size;
  final double borderRadius;
  final Uint8List? previewBytes;

  const StockImage({
    super.key,
    required this.imageUrl,
    required this.itemName,
    this.size = 40,
    this.borderRadius = 8,
    this.previewBytes,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFF3F4F6),
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (previewBytes != null) {
      return Image.memory(
        previewBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildPlaceholder(),
      );
    }

    final img = imageUrl.trim();
    if (img.isEmpty) {
      return _buildPlaceholder();
    }

    if (img.startsWith('data:image') ||
        (img.length > 100 && !img.startsWith('http') && !img.contains('\\') && !img.contains('/'))) {
      try {
        final cleanBase64 = img.contains(',') ? img.split(',').last : img;
        final bytes = base64Decode(cleanBase64.replaceAll(RegExp(r'\s+'), ''));
        return Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildPlaceholder(),
        );
      } catch (_) {
        return _buildPlaceholder();
      }
    }

    if (img.startsWith('http://') || img.startsWith('https://')) {
      return Image.network(
        img,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildPlaceholder(),
      );
    }

    if (fileExists(img) ||
        img.contains(':\\') ||
        img.contains(':/') ||
        (img.startsWith('/') && !img.startsWith('/assets'))) {
      return buildPlatformFileImage(
        img,
        width: size,
        height: size,
        fit: BoxFit.cover,
        fallback: _buildPlaceholder(),
      );
    }

    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    final letter = itemName.trim().isNotEmpty ? itemName.trim()[0].toUpperCase() : '?';
    return Container(
      color: AppTheme.orange.withValues(alpha: 0.12),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: AppTheme.orange,
          fontWeight: FontWeight.bold,
          fontSize: size * 0.42,
        ),
      ),
    );
  }
}
