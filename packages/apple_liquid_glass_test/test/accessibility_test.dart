import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// What [GlassTraits] reads for each trait a [GlassTraitsOverrideData] sets,
/// by the name of its diagnostics property.
final _reads = <String, Object? Function(GlassTraits traits)>{
  'brightness': (traits) => traits.brightness,
  'interfaceLevel': (traits) => traits.interfaceLevel,
  'highContrast': (traits) => traits.highContrast,
  'boldText': (traits) => traits.boldText,
  'onOffSwitchLabels': (traits) => traits.onOffSwitchLabels,
  'reduceMotion': (traits) => traits.reduceMotion,
  'prefersCrossFade': (traits) => traits.prefersCrossFade,
  'reduceTransparency': (traits) => traits.reduceTransparency,
  'showBorders': (traits) => traits.showBorders,
  'reduceHighlighting': (traits) => traits.reduceHighlighting,
  'glassSliderPosition': (traits) => traits.glassSliderPosition,
  'prefersReducedResourceUsage': (traits) => traits.prefersReducedResourceUsage,
};

List<DiagnosticsNode> _propertiesOf(GlassTraitsOverrideData traits) =>
    traits.toDiagnosticsNode().getProperties();

Iterable<DiagnosticsNode> _setBy(GlassAccessibilitySetting setting) =>
    _propertiesOf(setting.traits).where((property) => property.value != null);

/// What a widget under a setting read.
typedef _Read = ({
  MediaQueryData outer,
  MediaQueryData media,
  TextDirection direction,
  GlassTraits traits,
  GlassResolvedColorScheme colors,
});

Future<_Read> _pumpUnder(
  WidgetTester tester,
  GlassAccessibilitySetting setting,
) async {
  late MediaQueryData outer;
  late _Read read;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData.fromView(
        tester.view,
      ).copyWith(padding: const EdgeInsets.only(top: 47, bottom: 34)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: Builder(
            builder: (context) {
              outer = MediaQuery.of(context);
              return setting.wrap(
                Builder(
                  builder: (context) {
                    read = (
                      outer: outer,
                      media: MediaQuery.of(context),
                      direction: Directionality.of(context),
                      traits: GlassTraits.of(context),
                      colors: GlassTheme.colorsOf(context),
                    );
                    return const SizedBox.expand();
                  },
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  return read;
}

void main() {
  test('every trait GlassTraitsOverrideData carries has a row of traits '
      'that sets it', () {
    final names = [
      for (final property in _propertiesOf(const GlassTraitsOverrideData()))
        property.name!,
    ];
    expect(names, isNotEmpty);
    expect(_reads.keys, unorderedEquals(names));
    for (final name in names) {
      expect(
        GlassAccessibilitySettings.traits.where(
          (setting) => _setBy(setting).any((property) => property.name == name),
        ),
        isNotEmpty,
        reason: 'no row sets $name',
      );
    }
  });

  test('textSizes are the eleven Dynamic Type sizes besides Large, '
      'ascending', () {
    final sizes = GlassAccessibilitySettings.textSizes;
    expect(
      [for (final size in sizes) size.name],
      [
        'xSmall',
        'small',
        'medium',
        'xLarge',
        'xxLarge',
        'xxxLarge',
        'AX1',
        'AX2',
        'AX3',
        'AX4',
        'AX5',
      ],
    );
    final scales = [for (final size in sizes) size.textScale];
    expect(scales, isNot(contains(1)));
    for (var i = 1; i < scales.length; i++) {
      expect(scales[i], greaterThan(scales[i - 1]));
    }
    expect(
      scales.last * GlassTextRole.body.size,
      GlassTextRole.body.sizes.last,
    );
    for (final size in sizes) {
      expect(size.traits, const GlassTraitsOverrideData());
      expect(size.direction, TextDirection.ltr);
    }
  });

  test('all is the text sizes, the traits and the combined row, each '
      'named once', () {
    final all = GlassAccessibilitySettings.all;
    expect(all, hasLength(25));
    expect(all.take(11), GlassAccessibilitySettings.textSizes);
    expect(all.skip(11).take(13), GlassAccessibilitySettings.traits);
    expect({for (final setting in all) setting.name}, hasLength(all.length));
    expect(
      all.last,
      GlassAccessibilitySetting(
        name: 'AX5 bold dark right to left',
        textScale: GlassAccessibilitySettings.textSizes.last.textScale,
        direction: TextDirection.rtl,
        traits: const GlassTraitsOverrideData(
          brightness: Brightness.dark,
          highContrast: true,
          boldText: true,
        ),
      ),
    );
  });

  testWidgets('wrap applies the text scale, the direction and the traits '
      'and keeps the rest of the media', (tester) async {
    final setting = GlassAccessibilitySettings.all.last;
    final read = await _pumpUnder(tester, setting);
    expect(read.media.textScaler, TextScaler.linear(setting.textScale));
    expect(read.direction, TextDirection.rtl);
    expect(read.traits.brightness, Brightness.dark);
    expect(read.traits.boldText, isTrue);
    expect(read.traits.highContrast, isTrue);
    expect(
      read.media,
      read.outer.copyWith(
        textScaler: TextScaler.linear(setting.textScale),
        platformBrightness: Brightness.dark,
        boldText: true,
        highContrast: true,
      ),
    );
    expect(read.media.padding, const EdgeInsets.only(top: 47, bottom: 34));
  });

  testWidgets('a widget under wrap reads every trait a row sets at the '
      "row's value", (tester) async {
    for (final setting in GlassAccessibilitySettings.traits) {
      final read = await _pumpUnder(tester, setting);
      for (final property in _setBy(setting)) {
        expect(
          _reads[property.name]!(read.traits),
          property.value,
          reason: '${setting.name}: ${property.name}',
        );
      }
      expect(read.media.textScaler, TextScaler.linear(setting.textScale));
      expect(read.direction, setting.direction);
    }
  });

  testWidgets('the dark row resolves the theme dark', (tester) async {
    final dark = GlassAccessibilitySettings.traits.firstWhere(
      (setting) => setting.name == 'dark',
    );
    final light = await _pumpUnder(
      tester,
      const GlassAccessibilitySetting(name: 'light'),
    );
    final read = await _pumpUnder(tester, dark);
    final label = GlassDynamicColor.resolveWith(
      GlassColors.label,
      const GlassTraits(brightness: Brightness.dark),
    );
    expect(read.colors.label, label);
    expect(light.colors.label, isNot(label));
  });

  test('a setting equals one built from its fields at run time, hash code '
      'included, and no setting that differs in one field', () {
    final bold = GlassAccessibilitySettings.traits.firstWhere(
      (setting) => setting.name == 'Bold Text',
    );
    expect(bold.traits.boldText, isTrue);
    GlassAccessibilitySetting copy({
      String? name,
      double? textScale,
      TextDirection? direction,
      GlassTraitsOverrideData? traits,
    }) => GlassAccessibilitySetting(
      name: name ?? bold.name,
      textScale: textScale ?? bold.textScale,
      direction: direction ?? bold.direction,
      traits: traits ?? bold.traits,
    );

    final built = copy();
    expect(built, isNot(same(bold)));
    expect(built, bold);
    expect(built.hashCode, bold.hashCode);
    for (final other in [
      copy(name: 'Bold'),
      copy(textScale: 2),
      copy(direction: TextDirection.rtl),
      copy(traits: const GlassTraitsOverrideData()),
    ]) {
      expect(other, isNot(bold));
    }
    expect(bold.toString(), contains('Bold Text'));
  });
}
