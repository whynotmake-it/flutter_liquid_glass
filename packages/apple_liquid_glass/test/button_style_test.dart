import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  GlassThemeData theme = const GlassThemeData(),
  Brightness brightness = Brightness.light,
}) => MediaQuery(
  data: MediaQueryData(platformBrightness: brightness),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: GlassTheme(
        data: theme,
        child: Center(child: child),
      ),
    ),
  ),
);

Color? _label(WidgetTester tester) => tester
    .widget<DefaultTextStyle>(
      find
          .ancestor(
            of: find.text('Go'),
            matching: find.byType(DefaultTextStyle),
          )
          .first,
    )
    .style
    .color;

Glass _glass(WidgetTester tester) =>
    tester.widget<GlassSurface>(find.byType(GlassSurface)).glass;

Color? _tint(WidgetTester tester) => GlassDynamicColor.maybeResolve(
  _glass(tester).tint,
  tester.element(find.byType(GlassSurface)),
);

void main() {
  group('contract', () {
    testWidgets('every variant draws with a default for every required field '
        'in every state', (tester) async {
      final states = WidgetStatesController();
      addTearDown(states.dispose);
      final variants = <Widget Function(VoidCallback?)>[
        (onPressed) => GlassButton(
          onPressed: onPressed,
          statesController: states,
          child: const Text('Go'),
        ),
        (onPressed) => GlassButton.prominent(
          onPressed: onPressed,
          statesController: states,
          child: const Text('Go'),
        ),
        (onPressed) => GlassButton.clear(
          onPressed: onPressed,
          statesController: states,
          child: const Text('Go'),
        ),
        (onPressed) => GlassButton.prominentClear(
          onPressed: onPressed,
          statesController: states,
          child: const Text('Go'),
        ),
        (onPressed) => GlassButton.plain(
          onPressed: onPressed,
          statesController: states,
          child: const Text('Go'),
        ),
      ];
      GlassButtonLabel label() =>
          tester.widget<GlassButtonLabel>(find.byType(GlassButtonLabel));
      void expectDrawn() {
        expect(tester.takeException(), isNull);
        expect(label().controlSize, GlassControlSize.medium);
        expect(label().foregroundColor.a, greaterThan(0));
        expect(label().textStyle?.fontSize, isNotNull);
        expect(label().padding, isNotNull);
        expect(label().iconSize, greaterThan(0));
        expect(label().minimumSize.isFinite, isTrue);
      }

      for (final variant in variants) {
        await tester.pumpWidget(_app(variant(() {})));
        expectDrawn();
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(GlassButton)),
        );
        await tester.pump();
        expect(states.value, contains(WidgetState.pressed));
        expectDrawn();
        await gesture.up();
        await tester.pump();
        await tester.pumpWidget(_app(variant(null)));
        expect(states.value, contains(WidgetState.disabled));
        expectDrawn();
      }
    });

    test('an empty style merges as nothing, and every field survives a '
        'merge and the ends of a lerp', () {
      final a = GlassButton.styleFrom(
        backgroundColor: const Color(0xFF010101),
        foregroundColor: const Color(0xFF020202),
        iconColor: const Color(0xFF030303),
        textStyle: const TextStyle(fontSize: 11),
        padding: const EdgeInsets.all(1),
        minimumSize: const Size(10, 10),
        iconSize: 12,
        focusColor: const Color(0xFF040404),
        hoverColor: const Color(0x05050505),
      );
      final b = GlassButton.styleFrom(
        backgroundColor: const Color(0xFF0A0A0A),
        foregroundColor: const Color(0xFF0B0B0B),
        iconColor: const Color(0xFF0C0C0C),
        textStyle: const TextStyle(fontSize: 21),
        padding: const EdgeInsets.all(2),
        minimumSize: const Size(20, 20),
        iconSize: 22,
        focusColor: const Color(0xFF0D0D0D),
        hoverColor: const Color(0x0E0E0E0E),
      );
      expect(const GlassButtonStyle().merge(a), a);
      expect(a.merge(null), a);
      expect(a.merge(const GlassButtonStyle()), a);

      List<Object?> values(GlassButtonStyle style) => [
        style.backgroundColor!.resolve({}),
        style.foregroundColor!.resolve({}),
        style.iconColor!.resolve({}),
        style.textStyle!.resolve({}),
        style.padding!.resolve({}),
        style.minimumSize!.resolve({}),
        style.iconSize!.resolve({}),
        style.focusColor,
        style.hoverColor,
      ];
      expect(values(const GlassButtonStyle().merge(b)), values(b));
      expect(values(a.lerp(b, 0)), values(a));
      expect(values(a.lerp(b, 1)), values(b));
    });

    test('a merge falls through state by state', () {
      const pressedOnly = GlassButtonStyle(
        foregroundColor: WidgetStateProperty.fromMap({
          WidgetState.pressed: Color(0xFFFF0000),
        }),
      );
      final merged = pressedOnly.merge(
        GlassButton.styleFrom(foregroundColor: const Color(0xFF00FF00)),
      );
      expect(
        merged.foregroundColor!.resolve({WidgetState.pressed}),
        const Color(0xFFFF0000),
      );
      expect(merged.foregroundColor!.resolve({}), const Color(0xFF00FF00));
    });

    test('a text style set on both sides of a merge merges attribute by '
        'attribute in a state both set', () {
      const bold = GlassButtonStyle(
        textStyle: WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w600),
        ),
      );
      const pressed = GlassButtonStyle(
        textStyle: WidgetStateProperty.fromMap({
          WidgetState.pressed: TextStyle(fontSize: 15, letterSpacing: 1),
        }),
      );
      final merged = bold.merge(pressed);
      expect(
        merged.textStyle!.resolve({WidgetState.pressed}),
        const TextStyle(
          fontSize: 15,
          letterSpacing: 1,
          fontWeight: FontWeight.w600,
        ),
      );
      expect(
        merged.textStyle!.resolve({}),
        const TextStyle(fontWeight: FontWeight.w600),
      );
      expect(bold.merge(pressed), merged);
    });
  });

  testWidgets("a small button given only a weight keeps its role's size and "
      "the theme's role style under it", (tester) async {
    await tester.pumpWidget(
      _app(
        GlassButton(
          onPressed: () {},
          style: GlassButton.styleFrom(
            controlSize: GlassControlSize.small,
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
          ),
          child: const Text('Go'),
        ),
        theme: const GlassThemeData(
          textTheme: GlassTextTheme(
            subheadline: TextStyle(letterSpacing: 2),
          ),
        ),
      ),
    );
    final drawn = tester
        .renderObject<RenderParagraph>(find.text('Go'))
        .text
        .style!;
    expect(drawn.fontSize, 15);
    expect(drawn.fontWeight, FontWeight.w600);
    expect(drawn.letterSpacing, 2);
  });

  group('looks', () {
    testWidgets('dark mode, the scheme and the primary color reach the '
        'defaults', (tester) async {
      await tester.pumpWidget(
        _app(
          GlassButton(onPressed: () {}, child: const Text('Go')),
          brightness: Brightness.dark,
        ),
      );
      expect(_label(tester), isSameColorAs(const Color(0xFFFFFFFF)));

      await tester.pumpWidget(
        _app(
          GlassButton(onPressed: () {}, child: const Text('Go')),
          theme: const GlassThemeData(
            colorScheme: GlassColorScheme(label: Color(0xFF111111)),
          ),
        ),
      );
      expect(_label(tester), isSameColorAs(const Color(0xFF111111)));

      await tester.pumpWidget(
        _app(
          GlassButton.prominent(onPressed: () {}, child: const Text('Go')),
          theme: const GlassThemeData(primaryColor: Color(0xFFAA00AA)),
        ),
      );
      expect(_tint(tester), isSameColorAs(const Color(0xFFAA00AA)));
      expect(_glass(tester).isClear, isFalse);

      await tester.pumpWidget(
        _app(
          const GlassButton.prominentClear(onPressed: null, child: Text('Go')),
        ),
      );
      expect(_tint(tester), isSameColorAs(const Color(0xFFD1D1D6)));
      expect(_glass(tester).isClear, isTrue);
      expect(_label(tester), isSameColorAs(const Color(0x4C3C3C43)));
    });

    testWidgets("the theme's one button style styles every kind; the widget "
        'style wins; WidgetStatePropertyAll(null) hands a field on', (
      tester,
    ) async {
      final theme = GlassThemeData(
        styles: [
          GlassButton.styleFrom(
            foregroundColor: const Color(0xFF00AA00),
          ),
        ],
      );
      await tester.pumpWidget(
        _app(
          GlassButton(onPressed: () {}, child: const Text('Go')),
          theme: theme,
        ),
      );
      expect(_label(tester), isSameColorAs(const Color(0xFF00AA00)));

      for (final kind in [
        GlassButton.prominent(onPressed: () {}, child: const Text('Go')),
        GlassButton.plain(onPressed: () {}, child: const Text('Go')),
        GlassButton.gray(onPressed: () {}, child: const Text('Go')),
      ]) {
        await tester.pumpWidget(_app(kind, theme: theme));
        expect(_label(tester), isSameColorAs(const Color(0xFF00AA00)));
      }

      await tester.pumpWidget(
        _app(
          GlassButton(
            onPressed: () {},
            style: GlassButton.styleFrom(
              foregroundColor: const Color(0xFFAA0000),
            ),
            child: const Text('Go'),
          ),
          theme: theme,
        ),
      );
      expect(_label(tester), isSameColorAs(const Color(0xFFAA0000)));

      await tester.pumpWidget(
        _app(
          GlassButton(
            onPressed: () {},
            style: GlassButton.styleFrom(
              foregroundColor: const Color(0xFFAA0000),
            ).copyWith(foregroundColor: const WidgetStatePropertyAll(null)),
            child: const Text('Go'),
          ),
          theme: theme,
        ),
      );
      expect(_label(tester), isSameColorAs(const Color(0xFF00AA00)));
    });

    testWidgets('icons follow the foreground without an icon color', (
      tester,
    ) async {
      late Color? icon;
      await tester.pumpWidget(
        _app(
          GlassButton(
            onPressed: () {},
            style: GlassButton.styleFrom(
              foregroundColor: const Color(0xFFAA0000),
            ),
            child: Builder(
              builder: (context) {
                icon = IconTheme.of(context).color;
                return const Text('Go');
              },
            ),
          ),
        ),
      );
      expect(icon, isSameColorAs(const Color(0xFFAA0000)));
    });

    testWidgets('styleFrom sets disabled values apart', (tester) async {
      await tester.pumpWidget(
        _app(
          GlassButton(
            onPressed: null,
            style: GlassButton.styleFrom(
              foregroundColor: const Color(0xFF00AA00),
              disabledForegroundColor: const Color(0xFF555555),
            ),
            child: const Text('Go'),
          ),
        ),
      );
      expect(_label(tester), isSameColorAs(const Color(0xFF555555)));
    });

    testWidgets('the focus and hover colors come from the widget, then the '
        'theme, then the renderer', (tester) async {
      GlassSurface surface() =>
          tester.widget<GlassSurface>(find.byType(GlassSurface));
      const theme = GlassThemeData(
        styles: [
          GlassButtonStyle(
            focusColor: Color(0xFF00AA00),
            hoverColor: Color(0x10000000),
          ),
        ],
      );
      await tester.pumpWidget(
        _app(
          GlassButton(onPressed: () {}, child: const Text('Go')),
        ),
      );
      expect(surface().focusColor, isNull);
      expect(surface().hoverColor, isNull);
      expect(surface().states, isNotNull);
      await tester.pumpWidget(
        _app(
          GlassButton(onPressed: () {}, child: const Text('Go')),
          theme: theme,
        ),
      );
      expect(surface().focusColor, const Color(0xFF00AA00));
      expect(surface().hoverColor, const Color(0x10000000));
      await tester.pumpWidget(
        _app(
          GlassButton(
            onPressed: () {},
            style: const GlassButtonStyle(focusColor: Color(0x00000000)),
            child: const Text('Go'),
          ),
          theme: theme,
        ),
      );
      expect(surface().focusColor, const Color(0x00000000));
      expect(surface().hoverColor, const Color(0x10000000));
    });
  });

  group('plain', () {
    testWidgets('draws no glass and its label in the primary color, '
        'systemBlue without one', (tester) async {
      await tester.pumpWidget(
        _app(GlassButton.plain(onPressed: () {}, child: const Text('Go'))),
      );
      expect(find.byType(GlassSurface), findsNothing);
      expect(_label(tester), isSameColorAs(GlassColors.systemBlue.color));

      await tester.pumpWidget(
        _app(
          GlassButton.plain(onPressed: () {}, child: const Text('Go')),
          theme: const GlassThemeData(primaryColor: Color(0xFFAA00AA)),
        ),
      );
      expect(_label(tester), isSameColorAs(const Color(0xFFAA00AA)));
    });

    testWidgets("pads its label 12 by 7 points, as UIKit's medium plain "
        'button', (tester) async {
      await tester.pumpWidget(
        _app(
          GlassButton.plain(
            onPressed: () {},
            child: const SizedBox(width: 51, height: 20.33),
          ),
        ),
      );
      final size = tester.getSize(find.byType(RawGlassButton));
      expect(size.width, closeTo(75, 1e-9));
      expect(size.height, closeTo(34.33, 1e-9));
    });

    testWidgets('a press dims the label to 0.75 at once and the lift brings '
        'it back at once', (tester) async {
      await tester.pumpWidget(
        _app(GlassButton.plain(onPressed: () {}, child: const Text('Go'))),
      );
      final blue = GlassColors.systemBlue.color;
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GlassButton)),
      );
      await tester.pump();
      expect(_label(tester), isSameColorAs(blue.withValues(alpha: 0.75)));
      await gesture.up();
      await tester.pump();
      expect(_label(tester), isSameColorAs(blue));
    });

    testWidgets('a mouse dims the label half as much as a press', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(GlassButton.plain(onPressed: () {}, child: const Text('Go'))),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byType(GlassButton)));
      await tester.pump();
      expect(
        _label(tester),
        isSameColorAs(GlassColors.systemBlue.color.withValues(alpha: 0.875)),
      );
    });

    testWidgets('a disabled one draws its label in tertiaryLabel', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const GlassButton.plain(onPressed: null, child: Text('Go'))),
      );
      final context = tester.element(find.byType(GlassButton));
      expect(
        _label(tester),
        isSameColorAs(
          GlassTheme.colorsOf(context).tertiaryLabel,
        ),
      );
    });
  });
}
