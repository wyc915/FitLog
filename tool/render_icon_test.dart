// Renders the app icon PNGs from the same widget used on the login screen.
// Run:  flutter test tool/render_icon_test.dart
// Then: dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const indigo = Color(0xFF4F46E5);
const indigoDark = Color(0xFF3730A3);
const size = 1024.0;

Widget _canvas({required bool background, required double iconFraction, Color? color}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: background
            ? const BoxDecoration(
                gradient: LinearGradient(
                  colors: [indigo, indigoDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              )
            : null,
        child: iconFraction > 0
            ? Icon(Icons.fitness_center, size: size * iconFraction, color: color ?? Colors.white)
            : null,
      ),
    );

Future<void> _render(WidgetTester tester, Widget w, String path) async {
  final key = GlobalKey();
  await tester.pumpWidget(Center(child: RepaintBoundary(key: key, child: w)));
  await tester.pump();
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('render app icons', (tester) async {
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? r'F:\dev\flutter';
    final font = File('$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
    await loader.load();

    tester.view.physicalSize = const Size(size, size);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // iOS / legacy: full-bleed gradient (the OS rounds the corners).
    await _render(tester, _canvas(background: true, iconFraction: 0.48), 'assets/icon/icon.png');
    // Android adaptive: launcher_icons adds a 16% inset, so 0.47 ends up ~0.32 of the canvas.
    await _render(tester, _canvas(background: true, iconFraction: 0), 'assets/icon/icon_bg.png');
    await _render(tester, _canvas(background: false, iconFraction: 0.47), 'assets/icon/icon_fg.png');
  });
}
