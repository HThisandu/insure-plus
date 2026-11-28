import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

bool localFileExists(String? path) {
  if (path == null || path.trim().isEmpty) return false;
  return File(path).existsSync();
}

Future<Uint8List?> readLocalFileBytes(String? path) async {
  if (path == null || path.trim().isEmpty) return null;
  final file = File(path);
  if (!file.existsSync()) return null;
  return file.readAsBytes();
}

Widget? buildLocalFileImage(
  String? path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) {
  if (!localFileExists(path)) return null;
  return Image.file(
    File(path!),
    width: width,
    height: height,
    fit: fit,
  );
}
