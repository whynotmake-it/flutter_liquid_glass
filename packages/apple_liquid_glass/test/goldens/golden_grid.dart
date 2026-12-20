import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';

import '../support/capturing_view.dart';

/// Whether this host cannot draw the references: they are rendered on macOS
/// 27.2.1 with full glass, and another GPU or backend draws other pixels.
bool get skipGlassGoldens =>
    !Platform.isMacOS || !ui.ImageFilter.isShaderFilterSupported;

/// The font of a golden's labels and of the glass widgets' text in it:
/// alchemist's Roboto, which the renderer's goldens label with, as
/// flutter_tester has no system font.
const goldenFontFamily = 'Roboto';

/// Loads [goldenFontFamily] from alchemist's assets, once per test file.
Future<void> loadGoldenFont() async {
  final loader = FontLoader(goldenFontFamily);
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    loader.addFont(
      rootBundle.load(
        'packages/alchemist/assets/fonts/Roboto/Roboto-$weight.ttf',
      ),
    );
  }
  await loader.load();
}

/// Brings a settled cell to the state it is captured in, and returns what
/// ends that state after the capture, such as a finger's lift.
typedef GoldenAction = Future<AsyncCallback?> Function(WidgetTester tester);

/// The text scale of AX3, the size iOS draws body text at 40 points where it
/// draws it at 17 by default.
const goldenAX3 = TextScaler.linear(40 / 17);

/// One image of a golden grid: [child] alone in a view of the grid's cell
/// size, on a backdrop of [brightness], drawn by [renderer].
final class const GoldenCell({
  /// What the cell shows, centered on the backdrop.
  required final Widget child,

  /// The appearance the cell's scope gives its widgets.
  final Brightness brightness = Brightness.light,

  /// The renderer of the cell's glass.
  final GlassRenderer renderer = const LiquidGlassRenderer(),

  /// The system's other settings the cell's scope gives its widgets, such
  /// as Increase Contrast or Reduce Transparency; its brightness is
  /// [brightness].
  final GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),

  /// The cell's reading direction.
  final TextDirection textDirection = TextDirection.ltr,

  /// The cell's text size, such as [goldenAX3].
  final TextScaler textScaler = TextScaler.noScaling,

  /// What brings the cell to its state once its motion has rested.
  final GoldenAction? act,

  /// The clock the cell's [child] moves on, held at a moment: the cell is
  /// wrapped in its [MotionClockScope], and the grid does not rest the
  /// motion after [act], which runs the clock to the moment the cell
  /// shows. Its [child] has rested or holds nothing on it before [act].
  final ManualMotionClock? clock,

  /// Checks, before the capture, that the cell holds the state its column
  /// names, so a cell that missed its state fails rather than passing as
  /// another.
  final VoidCallback? verify,
});

/// A finger held on the center of [target] for the capture, lifted after.
Future<AsyncCallback?> holdDown(WidgetTester tester, Finder target) async {
  final finger = await tester.startGesture(tester.getCenter(target));
  return finger.up;
}

/// Keyboard focus drawn as a keyboard user sees it: the cell's widget takes
/// focus by its own `autofocus`, and this shows the focus highlight until
/// the capture is done.
Future<AsyncCallback?> showKeyboardFocus(WidgetTester tester) async {
  final focus = FocusManager.instance;
  final strategy = focus.highlightStrategy;
  focus.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  return () async => focus.highlightStrategy = strategy;
}

/// Compares a labelled grid of cells with the golden image at [path].
///
/// Each cell is pumped alone into a view of [cellSize] logical points at
/// [pixelRatio], under the kit's [GlassTestScope] in [goldenFontFamily]
/// with the cell's brightness, traits, renderer, reading direction and text
/// size, waits out what glass loads off the frame, rests its motion
/// ([GlassTester.settleMotion]), takes its state, rests again and is
/// captured as the view renders it, so every cell takes its own keyboard
/// focus and finger, and no cell depends on the cells before it. A cell
/// held on its own [GoldenCell.clock] is captured at the moment its action
/// ran the clock to, with no rest after it. Shadows draw with their blur,
/// as an app draws them, where flutter_test would draw them sharp
/// ([debugDisableShadows]). The cells are drawn pixel for pixel under their
/// column labels, each row after its label.
Future<void> expectGoldenGrid(
  WidgetTester tester,
  String path, {
  required List<String> columns,
  required Map<String, List<GoldenCell>> rows,
  required Size cellSize,
  double pixelRatio = 2,
}) async {
  assert(
    rows.values.every((cells) => cells.length == columns.length),
    'Every row has a cell for each column.',
  );
  final view = CapturingView(
    tester,
    logicalSize: cellSize,
    pixelRatio: pixelRatio,
  );
  final images = <ui.Image>[];
  final shadowsWereOff = debugDisableShadows;
  debugDisableShadows = false;
  try {
    for (final cell in rows.values.expand((cells) => cells)) {
      await view.empty();
      FlutterGpuGeometryRenderer.debugResetPages();
      await tester.pumpWidget(
        View(view: view, child: _CellShell(cell)),
        wrapWithView: false,
      );
      await loadGlass(tester);
      await tester.settleMotion();
      final end = await cell.act?.call(tester);
      final held = cell.clock != null;
      if (!held) await tester.settleMotion();
      cell.verify?.call();
      await view.rastered();
      images.add(view.last.clone());
      await end?.call();
      if (!held) await tester.settleMotion();
    }
    await view.empty();
    final grid = _stitch(
      images,
      columns: columns,
      rows: rows.keys.toList(),
      cellSize: cellSize,
      pixelRatio: pixelRatio,
    );
    images.add(grid);
    await expectLater(grid, matchesGoldenFile(path));
  } finally {
    debugDisableShadows = shadowsWereOff;
    for (final image in images) {
      image.dispose();
    }
  }
}

const _labelWidth = 120.0;
const _headerHeight = 28.0;
const _labelColor = Color(0xFF000000);
const _sheetColor = Color(0xFFFFFFFF);

ui.Image _stitch(
  List<ui.Image> cells, {
  required List<String> columns,
  required List<String> rows,
  required Size cellSize,
  required double pixelRatio,
}) {
  final size = Size(
    _labelWidth + cellSize.width * columns.length,
    _headerHeight + cellSize.height * rows.length,
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(pixelRatio)
    ..drawRect(Offset.zero & size, Paint()..color = _sheetColor);
  for (final (i, label) in columns.indexed) {
    _label(
      canvas,
      label,
      Rect.fromLTWH(
        _labelWidth + cellSize.width * i,
        0,
        cellSize.width,
        _headerHeight,
      ),
      TextAlign.center,
    );
  }
  for (final (row, label) in rows.indexed) {
    final top = _headerHeight + cellSize.height * row;
    _label(
      canvas,
      label,
      Rect.fromLTWH(0, top, _labelWidth, cellSize.height),
      TextAlign.left,
    );
    for (var column = 0; column < columns.length; column++) {
      final image = cells[row * columns.length + column];
      canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        Offset(_labelWidth + cellSize.width * column, top) & cellSize,
        Paint()..filterQuality = FilterQuality.none,
      );
    }
  }
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(
      (size.width * pixelRatio).ceil(),
      (size.height * pixelRatio).ceil(),
    );
  } finally {
    picture.dispose();
  }
}

void _label(Canvas canvas, String text, Rect box, TextAlign align) {
  final builder =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            fontFamily: goldenFontFamily,
            fontSize: 12,
            textAlign: align,
            maxLines: 2,
          ),
        )
        ..pushStyle(ui.TextStyle(color: _labelColor))
        ..addText(text);
  final paragraph = builder.build()
    ..layout(ui.ParagraphConstraints(width: box.width - 16));
  canvas.drawParagraph(
    paragraph,
    Offset(box.left + 8, box.center.dy - paragraph.height / 2),
  );
  paragraph.dispose();
}

class const _CellShell(final GoldenCell cell) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    assert(
      cell.traits.brightness == null,
      "A cell's brightness is its own parameter.",
    );
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: cell.textScaler),
      child: Directionality(
        textDirection: cell.textDirection,
        child: GlassTestScope(
          theme: const GlassThemeData(fontFamily: goldenFontFamily),
          traits: cell.traits.copyWith(brightness: cell.brightness),
          child: GlassRendererScope(
            renderer: cell.renderer,
            child: CustomPaint(
              painter: _Backdrop(cell.brightness),
              child: Center(
                child: switch (cell.clock) {
                  final clock? => MotionClockScope(
                    clock: clock,
                    child: cell.child,
                  ),
                  null => cell.child,
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The system background of [brightness] crossed by soft vertical stripes,
/// so glass shows what it bends and blurs.
class const _Backdrop(final Brightness brightness) extends CustomPainter {
  static const _stripes = [
    Color(0x80FF3B30),
    Color(0x80FFCC00),
    Color(0x8034C759),
    Color(0x80007AFF),
  ];
  static const _stripeWidth = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = brightness == Brightness.light
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF000000),
    );
    for (var i = 0; i * _stripeWidth * 2 < size.width; i++) {
      canvas.drawRect(
        Rect.fromLTWH(i * _stripeWidth * 2, 0, _stripeWidth, size.height),
        Paint()..color = _stripes[i % _stripes.length],
      );
    }
  }

  @override
  bool shouldRepaint(_Backdrop oldDelegate) =>
      brightness != oldDelegate.brightness;
}
