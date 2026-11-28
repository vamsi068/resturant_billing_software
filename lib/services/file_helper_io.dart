import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';

Future<Uint8List?> readFileBytes(String? path) async {
  if (path == null || path.isEmpty) return null;
  try {
    final file = File(path);
    if (await file.exists()) {
      return await file.readAsBytes();
    }
  } catch (_) {}
  return null;
}

bool fileExists(String path) {
  if (path.isEmpty) return false;
  try {
    return File(path).existsSync();
  } catch (_) {
    return false;
  }
}

Future<String?> saveUploadedImage(Uint8List bytes, String fileName) async {
  try {
    final dir = Directory('uploads');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    final cleanExt = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
    final safeName = 'dish_${DateTime.now().millisecondsSinceEpoch}.$cleanExt';
    final targetPath = '${dir.path}/$safeName';
    final file = File(targetPath);
    await file.writeAsBytes(bytes);
    return file.absolute.path;
  } catch (e) {
    debugPrint('Save local upload error: $e');
    return null;
  }
}

Widget buildPlatformFileImage(String path, {double? width, double? height, BoxFit fit = BoxFit.cover, required Widget fallback}) {
  try {
    final file = File(path);
    if (file.existsSync()) {
      return Image.file(
        file,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
  } catch (_) {}
  return fallback;
}
