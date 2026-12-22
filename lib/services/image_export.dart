import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

/// Сохраняет содержимое виджета (обёрнутого в RepaintBoundary) в PNG-файл
/// во временной папке и возвращает путь к нему.
Future<File?> captureBoundaryToPng(GlobalKey boundaryKey) async {
  final context = boundaryKey.currentContext;
  if (context == null) return null;
  final boundary = context.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 3.0);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  if (byteData == null) return null;
  final bytes = byteData.buffer.asUint8List();
  final dir = await getTemporaryDirectory();
  final file = File(
    '${dir.path}/qr_${DateTime.now().millisecondsSinceEpoch}.png',
  );
  await file.writeAsBytes(bytes);
  return file;
}
