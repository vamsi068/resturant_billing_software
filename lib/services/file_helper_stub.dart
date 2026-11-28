import 'dart:typed_data';
import 'package:flutter/material.dart';

Future<Uint8List?> readFileBytes(String? path) async => null;

bool fileExists(String path) => false;

Future<String?> saveUploadedImage(Uint8List bytes, String fileName) async => null;

Widget buildPlatformFileImage(String path, {double? width, double? height, BoxFit fit = BoxFit.cover, required Widget fallback}) => fallback;
