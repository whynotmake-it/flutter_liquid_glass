import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_webgl_laws/request.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

const _scenes = String.fromEnvironment('SCENES');
const _backdrops = String.fromEnvironment('BACKDROPS');
const _out = String.fromEnvironment('OUT');

Widget _pane(Json pane, Json theme) {
  final shapes = [
    for (final shape in pane['shapes']! as List<Object?>)
      RequestedShape.of(shape! as Json),
  ];
  Widget body = Stack(
    children: [
      for (final shape in shapes)
        Positioned.fromRect(
          rect: shape.rect,
          child: LiquidGlass.live(
            frame: AlwaysStoppedAnimation(
              LiquidGlassShapeFrame(
                shape: shape.outline,
                tint: shape.tint,
                visibility: shape.visibility,
              ),
            ),
            child: const SizedBox.expand(),
          ),
        ),
    ],
  );
  if (pane['blend'] case final num blend) {
    body = LiquidGlassBlendGroup(blend: blend.toDouble(), child: body);
  }
  return Positioned.fill(
    child: LiquidGlassTheme(
      data: themeOf({...theme, ...?pane['theme'] as Json?}),
      child: LiquidGlassLayer(
        settings: settingsOf(pane['settings']! as Json),
        child: body,
      ),
    ),
  );
}

Future<ui.Image> _decode(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}

void main() {
  final file = jsonDecode(File(_scenes).readAsStringSync()) as Json;
  final [width as num, height as num] = file['size']! as List<Object?>;
  final size = Size(width.toDouble(), height.toDouble());
  final ratio = (file['devicePixelRatio']! as num).toDouble();

  setUpAll(() async {
    installLiquidGlassComposer();
    await precacheLiquidGlass();
    debugLiquidGlassReadsCopies = true;
  });

  for (final MapEntry(key: name, :value) in (file['scenes']! as Json).entries) {
    final scene = value! as Json;
    testWidgets(name, (tester) async {
      debugDisableShadows = false;
      tester.view.physicalSize = size * ratio;
      tester.view.devicePixelRatio = ratio;
      addTearDown(tester.view.reset);
      final image = (await tester.runAsync(
        () => _decode('$_backdrops/${scene['backdrop']}.png'),
      ))!;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              Positioned.fill(
                child: RawImage(
                  image: image,
                  scale: ratio,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              for (final pane in scene['panes']! as List<Object?>)
                _pane(pane! as Json, scene['theme']! as Json),
            ],
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
      }
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final picture = (await tester.runAsync(
        () => layer.toImage(Offset.zero & size * ratio),
      ))!;
      final bytes = (await tester.runAsync(
        () => picture.toByteData(format: ui.ImageByteFormat.png),
      ))!;
      File('$_out/$name-flutter.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(Uint8List.sublistView(bytes));
      debugDisableShadows = true;
    }, skip: !ui.ImageFilter.isShaderFilterSupported);
  }
}
