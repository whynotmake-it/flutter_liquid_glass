@Tags(['golden'])
library;

import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The references are rendered on macOS 27.2.1 with full glass; another GPU
/// or backend draws other pixels.
final bool _skip = !Platform.isMacOS || !ui.ImageFilter.isShaderFilterSupported;

void _smallWindow(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(600, 400)
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Widget _onLiquidGlass(Widget home, {Key? key}) => GlassTestApp(
  key: key,
  builder: (context, page) =>
      GlassRendererScope(renderer: const LiquidGlassRenderer(), child: page!),
  home: home,
);

class const _Stripes({required final Widget child}) extends StatelessWidget {
  static const _colors = [
    Color(0xFFFF3B30),
    Color(0xFFFFCC00),
    Color(0xFF34C759),
    Color(0xFF007AFF),
  ];

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < 24; i++)
              Expanded(
                child: ColoredBox(
                  color: i.isEven
                      ? const Color(0xFFFFFFFF)
                      : _colors[i ~/ 2 % _colors.length],
                ),
              ),
          ],
        ),
      ),
      Center(child: child),
    ],
  );
}

class const _Screen() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _Stripes(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassButton(onPressed: () {}, child: const Text('Go')),
        const SizedBox(height: 16),
        GlassSwitch(value: true, onChanged: (_) {}),
        const SizedBox(height: 16),
        GlassSegmentedControl<int>(
          groupValue: 1,
          segments: const [
            GlassSegment(value: 0, label: Text('A')),
            GlassSegment(value: 1, label: Text('B')),
            GlassSegment(value: 2, label: Text('C')),
          ],
          onChanged: (_) {},
        ),
      ],
    ),
  );
}

class const _OtherScreen() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _Stripes(
    child: Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (var i = 0; i < 6; i++)
          GlassButton(onPressed: () {}, child: Text('Button $i')),
      ],
    ),
  );
}

void main() {
  testWidgets('a screen of liquid glass', skip: _skip, (tester) async {
    _smallWindow(tester);
    await tester.pumpWidget(_onLiquidGlass(const _Screen()));
    await tester.expectGlassGolden(
      find.byType(_Screen),
      'goldens/glass_screen.png',
    );
  });

  testWidgets('a widget of the screen, with the glass around it', skip: _skip, (
    tester,
  ) async {
    _smallWindow(tester);
    await tester.pumpWidget(_onLiquidGlass(const _Screen()));
    await tester.expectGlassGolden(
      find.byType(GlassSwitch),
      'goldens/glass_switch.png',
    );
  });

  testWidgets('a screen draws the same after other glass', skip: _skip, (
    tester,
  ) async {
    _smallWindow(tester);
    await tester.pumpWidget(_onLiquidGlass(const _OtherScreen()));
    await tester.settleMotion();
    await tester.pumpWidget(
      _onLiquidGlass(const _Screen(), key: const ValueKey('again')),
    );
    await tester.expectGlassGolden(
      find.byType(_Screen),
      'goldens/glass_screen.png',
    );
  });
}
