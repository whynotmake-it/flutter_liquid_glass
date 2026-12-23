import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  Brightness brightness = Brightness.light,
  GlassThemeData theme = const GlassThemeData(),
}) => MediaQuery(
  data: MediaQueryData(platformBrightness: brightness),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      theme: theme,
      child: Center(child: child),
    ),
  ),
);

int? _label(WidgetTester tester) => tester
    .widget<DefaultTextStyle>(
      find
          .ancestor(
            of: find.text('Go'),
            matching: find.byType(DefaultTextStyle),
          )
          .first,
    )
    .style
    .color
    ?.toARGB32();

PaintPattern _fills(Color color) => paints
  ..something(
    (method, arguments) => arguments.any(
      (argument) =>
          argument is Paint && argument.color.toARGB32() == color.toARGB32(),
    ),
  );

void main() {
  testWidgets("the theme's button style fills a gray, tinted or filled "
      'button, as it tints a glass one', (tester) async {
    const fill = Color(0xFF00AA00);
    final theme = GlassThemeData(
      styles: [GlassButton.styleFrom(backgroundColor: fill)],
    );
    for (final kind in [
      GlassButton.gray(onPressed: () {}, child: const Text('Go')),
      GlassButton.tinted(onPressed: () {}, child: const Text('Go')),
      GlassButton.filled(onPressed: () {}, child: const Text('Go')),
    ]) {
      await tester.pumpWidget(_app(kind, theme: theme));
      expect(find.byType(GlassButton), _fills(fill));
    }
  });

  testWidgets('a gray button fills with secondarySystemFill under a label '
      'in the label color, and dims both to 0.75 under a press', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(GlassButton.gray(onPressed: () {}, child: const Text('Go'))),
    );
    expect(find.byType(GlassSurface), findsNothing);
    expect(find.byType(GlassButton), _fills(const Color(0x29787880)));
    expect(_label(tester), 0xFF000000);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassButton)),
    );
    await tester.pump();
    expect(
      find.byType(GlassButton),
      _fills(const Color(0x29787880).withValues(alpha: 0x29 / 255 * 0.75)),
    );
    await gesture.up();
    await tester.pump();
  });

  testWidgets('a tinted button fills with the tint at 0.18 in light and 0.25 '
      'in dark under a tinted label; a filled one fills with the tint under '
      'white', (tester) async {
    await tester.pumpWidget(
      _app(GlassButton.tinted(onPressed: () {}, child: const Text('Go'))),
    );
    expect(
      find.byType(GlassButton),
      _fills(const Color(0xFF0088FF).withValues(alpha: 0x2E / 255)),
    );
    expect(_label(tester), 0xFF0088FF);
    await tester.pumpWidget(
      _app(
        GlassButton.tinted(onPressed: () {}, child: const Text('Go')),
        brightness: Brightness.dark,
      ),
    );
    expect(
      find.byType(GlassButton),
      _fills(const Color(0xFF0091FF).withValues(alpha: 0x40 / 255)),
    );
    await tester.pumpWidget(
      _app(GlassButton.filled(onPressed: () {}, child: const Text('Go'))),
    );
    expect(find.byType(GlassButton), _fills(const Color(0xFF0088FF)));
    expect(_label(tester), 0xFFFFFFFF);
  });

  testWidgets("a selected toggle takes UIKit's selected look: a plain or gray "
      'button the tinted look, a tinted one the filled look, regular glass '
      'the tint under white; filled, prominent and clear glass stay', (
    tester,
  ) async {
    const tint = Color(0xFF0088FF);
    final tintedFill = tint.withValues(alpha: 0x2E / 255);
    Color? glassTint() => GlassDynamicColor.maybeResolve(
      tester.widget<GlassSurface>(find.byType(GlassSurface)).glass.tint,
      tester.element(find.byType(GlassSurface)),
    );
    Future<void> pump(
      GlassButton Function({required bool? isSelected}) kind, {
      bool? isSelected = true,
    }) => tester.pumpWidget(_app(kind(isSelected: isSelected)));

    GlassButton plain({required bool? isSelected}) => GlassButton.plain(
      onPressed: () {},
      isSelected: isSelected,
      child: const Text('Go'),
    );
    await pump(plain, isSelected: false);
    expect(find.byType(GlassButtonFill), findsNothing);
    await pump(plain);
    expect(find.byType(GlassButton), _fills(tintedFill));
    expect(_label(tester), tint.toARGB32());

    await pump(
      ({required isSelected}) => GlassButton.gray(
        onPressed: () {},
        isSelected: isSelected,
        child: const Text('Go'),
      ),
    );
    expect(find.byType(GlassButton), _fills(tintedFill));
    expect(_label(tester), tint.toARGB32());

    for (final solid in [GlassButton.tinted, GlassButton.filled]) {
      await pump(
        ({required isSelected}) => solid(
          onPressed: () {},
          isSelected: isSelected,
          child: const Text('Go'),
        ),
      );
      expect(find.byType(GlassButton), _fills(tint));
      expect(_label(tester), 0xFFFFFFFF);
    }

    GlassButton regular({required bool? isSelected}) => GlassButton(
      onPressed: () {},
      isSelected: isSelected,
      child: const Text('Go'),
    );
    await pump(regular, isSelected: false);
    expect(glassTint(), isNull);
    expect(_label(tester), 0xFF000000);
    await pump(regular);
    expect(glassTint(), isSameColorAs(tint));
    expect(_label(tester), 0xFFFFFFFF);

    await pump(
      ({required isSelected}) => GlassButton.prominent(
        onPressed: () {},
        isSelected: isSelected,
        child: const Text('Go'),
      ),
    );
    expect(glassTint(), isSameColorAs(tint));
    expect(_label(tester), 0xFFFFFFFF);

    await pump(
      ({required isSelected}) => GlassButton.clear(
        onPressed: () {},
        isSelected: isSelected,
        child: const Text('Go'),
      ),
    );
    expect(glassTint(), isNull);
    expect(_label(tester), 0xFF000000);
  });

  testWidgets("an app's selected state on the states controller gives the "
      'selected look, and a press dims a toggle as the look it takes: a '
      "tinted look's fill to 0.65, a filled look's to 0.75", (tester) async {
    const tint = Color(0xFF0088FF);
    final states = WidgetStatesController({WidgetState.selected});
    addTearDown(states.dispose);
    await tester.pumpWidget(
      _app(
        GlassButton.gray(
          onPressed: () {},
          statesController: states,
          child: const Text('Go'),
        ),
      ),
    );
    expect(
      find.byType(GlassButton),
      _fills(tint.withValues(alpha: 0x2E / 255)),
    );
    Future<void> expectPressedFill(GlassButton button, Color fill) async {
      await tester.pumpWidget(_app(button));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GlassButton)),
      );
      await tester.pump();
      expect(find.byType(GlassButton), _fills(fill));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await expectPressedFill(
      GlassButton.gray(
        onPressed: () {},
        isSelected: true,
        child: const Text('Go'),
      ),
      tint.withValues(alpha: 0x2E / 255 * 0.65),
    );
    await expectPressedFill(
      GlassButton.tinted(
        onPressed: () {},
        isSelected: true,
        child: const Text('Go'),
      ),
      tint.withValues(alpha: 0.75),
    );
  });

  testWidgets('a disabled selected toggle draws as a disabled button', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const GlassButton.plain(
          onPressed: null,
          isSelected: true,
          child: Text('Go'),
        ),
      ),
    );
    expect(find.byType(GlassButtonFill), findsNothing);
    await tester.pumpWidget(
      _app(
        const GlassButton.tinted(
          onPressed: null,
          isSelected: true,
          child: Text('Go'),
        ),
      ),
    );
    expect(find.byType(GlassButton), _fills(const Color(0x1F787880)));
  });

  testWidgets('a disabled gray or filled button fills with (120, 120, 128) at '
      '0.12, 0.24 in dark, 0.18 and 0.30 under Increase Contrast', (
    tester,
  ) async {
    for (final (brightness, contrast, alpha) in [
      (Brightness.light, false, 0x1F),
      (Brightness.dark, false, 0x3D),
      (Brightness.light, true, 0x2E),
      (Brightness.dark, true, 0x4D),
    ]) {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            platformBrightness: brightness,
            highContrast: contrast,
          ),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: Center(
                child: GlassButton.filled(onPressed: null, child: Text('Go')),
              ),
            ),
          ),
        ),
      );
      expect(
        find.byType(GlassButton),
        _fills(Color.fromARGB(alpha, 120, 120, 128)),
        reason: '$brightness, contrast $contrast',
      );
    }
  });

  testWidgets('a pressed tinted button dims its fill to 0.65 and its label '
      'to 0.75', (tester) async {
    await tester.pumpWidget(
      _app(GlassButton.tinted(onPressed: () {}, child: const Text('Go'))),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassButton)),
    );
    await tester.pump();
    expect(
      find.byType(GlassButton),
      _fills(const Color(0xFF0088FF).withValues(alpha: 0x2E / 255 * 0.65)),
    );
    expect(
      _label(tester),
      const Color(0xFF0088FF).withValues(alpha: 0.75).toARGB32(),
    );
    await gesture.up();
    await tester.pump();
  });

  testWidgets('a shape outlines the glass of a glass button, the fill of a '
      'filled one and the hover of a plain one in place of their defaults', (
    tester,
  ) async {
    const shape = LiquidRoundedSuperellipse(radius: 8);
    final style = GlassButton.styleFrom(shape: shape);
    await tester.pumpWidget(
      _app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassButton(onPressed: () {}, style: style, child: const Text('A')),
            GlassButton.filled(
              onPressed: () {},
              style: style,
              child: const Text('Go'),
            ),
            GlassButton.plain(
              onPressed: () {},
              style: style,
              child: const Text('C'),
            ),
          ],
        ),
      ),
    );
    final raws = tester.widgetList<RawGlassButton>(find.byType(RawGlassButton));
    expect(raws.map((raw) => raw.shape), everyElement(shape));
    final filled = find.ancestor(
      of: find.text('Go'),
      matching: find.byType(GlassButton),
    );
    expect(
      filled,
      paints..something(
        (method, arguments) =>
            method == #drawRSuperellipse &&
            (arguments.first as RSuperellipse).tlRadiusX == 8,
      ),
    );
    await tester.pumpWidget(
      _app(GlassButton.filled(onPressed: () {}, child: const Text('Go'))),
    );
    expect(
      find.byType(GlassButton),
      paints..something(
        (method, arguments) =>
            method == #drawRSuperellipse &&
            (arguments.first as RSuperellipse).tlRadiusX == 31 / 2,
      ),
    );
    expect(
      tester.widget<RawGlassButton>(find.byType(RawGlassButton)).shape,
      LiquidRoundedSuperellipse.capsule,
    );
  });

  test('a style with a shape lerps into one without at the middle, and '
      'compares and merges by its shape', () {
    const shape = LiquidRoundedSuperellipse(radius: 8);
    final shaped = GlassButton.styleFrom(shape: shape);
    final none = GlassButton.styleFrom();
    expect(shaped.lerp(none, 0.1).shape, shape);
    expect(shaped.lerp(none, 0.9).shape, isNull);
    expect(none.lerp(shaped, 0.6).shape, shape);
    const other = LiquidRoundedSuperellipse(radius: 16);
    expect(
      shaped.lerp(GlassButton.styleFrom(shape: other), 0.5).shape,
      const LiquidRoundedSuperellipse(radius: 12),
    );
    expect(shaped, GlassButton.styleFrom(shape: shape));
    expect(shaped, isNot(none));
    expect(none.merge(shaped).shape, shape);
  });

  testWidgets('a disabled gray, tinted or filled button draws its disabled '
      'fill under a tertiaryLabel label', (tester) async {
    for (final button in const [
      GlassButton.gray(onPressed: null, child: Text('Go')),
      GlassButton.tinted(onPressed: null, child: Text('Go')),
      GlassButton.filled(onPressed: null, child: Text('Go')),
    ]) {
      await tester.pumpWidget(_app(button));
      expect(find.byType(GlassButton), _fills(const Color(0x1F787880)));
      expect(_label(tester), 0x4C3C3C43);
    }
  });

  testWidgets('a control size sets the text and the insets: small 15 point '
      'text 10 and 5 in, large 17 point text 20 and 15 in', (tester) async {
    Future<(Size, Size, double)> measure(GlassControlSize size) async {
      await tester.pumpWidget(
        _app(
          GlassButton.gray(
            onPressed: () {},
            style: GlassButton.styleFrom(controlSize: size),
            child: const Text('Go'),
          ),
        ),
      );
      return (
        tester.getSize(find.byType(GlassButton)),
        tester.getSize(find.text('Go')),
        tester
            .widget<RichText>(
              find.descendant(
                of: find.text('Go'),
                matching: find.byType(RichText),
              ),
            )
            .text
            .style!
            .fontSize!,
      );
    }

    final (small, smallText, smallFont) = await measure(GlassControlSize.small);
    expect(smallFont, 15);
    expect(small.width, smallText.width + 20);
    expect(small.height, smallText.height + 10);
    final (large, largeText, largeFont) = await measure(GlassControlSize.large);
    expect(largeFont, 17);
    expect(large.width, largeText.width + 40);
    expect(large.height, largeText.height + 30);
  });

  testWidgets('a loading button shows a spinner before its text, or in '
      "place of an icon, and grows by the spinner's width", (tester) async {
    await tester.pumpWidget(
      _app(GlassButton.gray(onPressed: () {}, child: const Text('Go'))),
    );
    final idle = tester.getSize(find.byType(GlassButton)).width;
    await tester.pumpWidget(
      _app(
        GlassButton.gray(
          onPressed: () {},
          loading: true,
          child: const Text('Go'),
        ),
      ),
    );
    expect(find.byType(GlassActivityIndicator), findsOneWidget);
    expect(find.text('Go'), findsOneWidget);
    expect(
      tester.getSize(find.byType(GlassButton)).width,
      idle + tester.getSize(find.byType(GlassActivityIndicator)).width,
    );
    await tester.pumpWidget(
      _app(
        GlassButton(
          onPressed: () {},
          loading: true,
          child: const Icon(IconData(0xe000)),
        ),
      ),
    );
    expect(find.byType(GlassActivityIndicator), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets("a primary button draws its title semibold in its control "
      "size's text, under a style's text unless it sets a weight; its "
      "subtitle and a normal button's title stay regular", (
    tester,
  ) async {
    TextStyle drawn(String text) =>
        tester.renderObject<RenderParagraph>(find.text(text)).text.style!;
    for (final (name, button) in [
      (
        'glass',
        (GlassButtonRole role, Widget? subtitle) => GlassButton(
          onPressed: () {},
          role: role,
          subtitle: subtitle,
          child: const Text('Go'),
        ),
      ),
      (
        'plain',
        (GlassButtonRole role, Widget? subtitle) => GlassButton.plain(
          onPressed: () {},
          role: role,
          subtitle: subtitle,
          child: const Text('Go'),
        ),
      ),
      (
        'filled',
        (GlassButtonRole role, Widget? subtitle) => GlassButton.filled(
          onPressed: () {},
          role: role,
          subtitle: subtitle,
          child: const Text('Go'),
        ),
      ),
    ]) {
      await tester.pumpWidget(_app(button(GlassButtonRole.normal, null)));
      final regular = drawn('Go');
      expect(regular.fontWeight, isNot(FontWeight.w600), reason: name);
      await tester.pumpWidget(_app(button(GlassButtonRole.primary, null)));
      expect(drawn('Go').fontWeight, FontWeight.w600, reason: name);
      expect(drawn('Go').fontSize, regular.fontSize, reason: name);
      await tester.pumpWidget(
        _app(button(GlassButtonRole.primary, const Text('More'))),
      );
      expect(drawn('More').fontWeight, isNot(FontWeight.w600), reason: name);
    }
    for (final (style, weight) in [
      (const TextStyle(letterSpacing: 1), FontWeight.w600),
      (const TextStyle(fontWeight: FontWeight.w300), FontWeight.w300),
    ]) {
      await tester.pumpWidget(
        _app(
          GlassButton(
            onPressed: () {},
            role: GlassButtonRole.primary,
            style: GlassButton.styleFrom(textStyle: style),
            child: const Text('Go'),
          ),
        ),
      );
      expect(drawn('Go').fontWeight, weight);
    }
  });

  testWidgets("a nested theme's control size reaches the buttons under it, "
      'glass and flat alike', (tester) async {
    await tester.pumpWidget(
      _app(
        GlassTheme(
          data: GlassThemeData(
            styles: [
              GlassButton.styleFrom(controlSize: GlassControlSize.small),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassButton(onPressed: () {}, child: const Text('Glass')),
              GlassButton.gray(onPressed: () {}, child: const Text('Gray')),
            ],
          ),
        ),
      ),
    );
    for (final text in ['Glass', 'Gray']) {
      expect(
        tester
            .renderObject<RenderParagraph>(find.text(text))
            .text
            .style!
            .fontSize,
        15,
        reason: text,
      );
    }
  });
}
