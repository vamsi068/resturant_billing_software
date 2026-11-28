import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'file_helper_stub.dart'
    if (dart.library.io) 'file_helper_io.dart' as impl;

Future<Uint8List?> readFileBytes(String? path) => impl.readFileBytes(path);

bool fileExists(String path) => impl.fileExists(path);

Future<String?> saveUploadedImage(Uint8List bytes, String fileName) => impl.saveUploadedImage(bytes, fileName);

Widget buildPlatformFileImage(String path, {double? width, double? height, BoxFit fit = BoxFit.cover, required Widget fallback}) =>
    impl.buildPlatformFileImage(path, width: width, height: height, fit: fit, fallback: fallback);
