import 'dart:typed_data';

import 'package:flutter/widgets.dart';

bool localFileExists(String? path) => false;

Future<Uint8List?> readLocalFileBytes(String? path) async => null;

Widget? buildLocalFileImage(
  String? path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) => null;
