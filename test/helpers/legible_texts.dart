import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// La tipografía de la app. La de las pruebas son cuadros sólidos que tapan el fondo.
Future<void> loadAppFont() =>
    (FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();

/// Los textos a la vista que casi no se distinguen de su fondo, según los píxeles
/// dibujados. Los de botones desactivados no cuentan: se ven tenues a propósito.
/// Necesita [loadAppFont].
Future<List<String>> illegibleTexts(WidgetTester tester, {double minContrast = 3}) async {
  final view = tester.binding.renderViews.single;
  late ui.Image image;
  final bytes = await tester.runAsync(() async {
    image = await (view.debugLayer! as OffsetLayer).toImage(view.paintBounds);
    return image.toByteData();
  });
  final pixels = Uint32List.view(bytes!.buffer);
  final ratio = tester.view.devicePixelRatio;

  final failures = <String>[];
  for (final element in find.byType(RichText).hitTestable().evaluate()) {
    final text = (element.widget as RichText).text.toPlainText().trim();
    // Los íconos y los emojis también son texto para Flutter; aquí importan las letras y los números.
    if (!text.contains(RegExp(r'[\p{L}\p{N}]', unicode: true)) || _isDisabled(element)) continue;
    final box = element.renderObject! as RenderBox;
    final rect = box.localToGlobal(Offset.zero) & box.size;

    final count = <int, int>{};
    for (var y = (rect.top * ratio).round(); y < rect.bottom * ratio; y++) {
      for (var x = (rect.left * ratio).round(); x < rect.right * ratio; x++) {
        if (x < 0 || y < 0 || x >= image.width || y >= image.height) continue;
        count.update(pixels[y * image.width + x], (n) => n + 1, ifAbsent: () => 1);
      }
    }
    if (count.isEmpty) continue;
    // El color más repetido es el fondo; el que más se aparta de él, el texto.
    final background = _luminance(count.entries.reduce((a, b) => a.value >= b.value ? a : b).key);
    final contrast = count.keys.map((c) => _contrast(_luminance(c), background)).reduce((a, b) => a > b ? a : b);
    if (contrast < minContrast) failures.add('«$text» (${contrast.toStringAsFixed(1)})');
  }
  image.dispose();
  return failures;
}

bool _isDisabled(Element element) {
  var disabled = false;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    disabled = widget is ButtonStyleButton && !widget.enabled;
    return !disabled && widget is! ButtonStyleButton;
  });
  return disabled;
}

/// Los píxeles vienen como RGBA; leídos de a 32 bits quedan ABGR.
double _luminance(int abgr) =>
    Color.fromARGB(255, abgr & 0xFF, (abgr >> 8) & 0xFF, (abgr >> 16) & 0xFF).computeLuminance();

double _contrast(double a, double b) => a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
