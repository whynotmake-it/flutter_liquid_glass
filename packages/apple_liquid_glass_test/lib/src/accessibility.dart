import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/src/app.dart';
import 'package:apple_liquid_glass_test/src/test_scope.dart';
import 'package:flutter/widgets.dart';

/// One setting a test runs a screen under: a Dynamic Type size, a reading
/// direction and the traits a [GlassTraitsOverride] sets, dark among them.
///
/// [wrap] applies it inside whatever shell the test pumps, typically in
/// [GlassTestApp.builder] or `WidgetsApp.builder`, under the app's
/// [GlassScope] or [GlassTestScope] and above the navigator, so what the
/// screen presents takes it too. A test per setting keeps each setting's
/// result its own:
///
/// ```dart
/// for (final setting in GlassAccessibilitySettings.all) {
///   testWidgets('checkout @ ${setting.name}', (tester) async {
///     await tester.pumpWidget(
///       GlassTestApp(
///         builder: (context, page) => setting.wrap(page!),
///         home: const CheckoutPage(),
///       ),
///     );
///     await tester.tap(find.text('Checkout'));
///     await tester.settleMotion();
///     expect(tester.takeException(), isNull);
///     await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
///   });
/// }
/// ```
///
/// See also:
///
///  * [GlassAccessibilitySettings], the settings iOS offers, one row each.
///  * [GlassTraitsOverride], which applies [traits].
@immutable
final class const GlassAccessibilitySetting({
  /// What a test calls the setting, such as `AX5` or `Bold Text`.
  required final String name,

  /// The scale of text: the body text's size at this setting over its size
  /// at Large, the default; 1 is Large.
  final double textScale = 1,

  /// The reading direction.
  final TextDirection direction = TextDirection.ltr,

  /// The traits the setting sets, such as Bold Text, or dark through
  /// [GlassTraitsOverrideData.brightness]; a null field keeps the enclosing
  /// value.
  final GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
}) {
  /// Creates a setting called [name]; the defaults are Large text, left to
  /// right, and no trait set.
  this;

  /// [child] under this setting: the enclosing `MediaQuery` with its
  /// `textScaler` at [textScale], a `Directionality` of [direction], and a
  /// [GlassTraitsOverride] of [traits]. The rest of the enclosing media
  /// stays.
  Widget wrap(Widget child) =>
      _AccessibilitySettingScope(setting: this, child: child);

  @override
  bool operator ==(Object other) =>
      other is GlassAccessibilitySetting &&
      other.name == name &&
      other.textScale == textScale &&
      other.direction == direction &&
      other.traits == traits;

  @override
  int get hashCode => Object.hash(name, textScale, direction, traits);

  @override
  String toString() =>
      'GlassAccessibilitySetting($name, text scale $textScale, '
      '${direction.name}, $traits)';
}

/// The accessibility settings iOS offers, one row each, for a test to run a
/// screen under: each Dynamic Type size and each trait a
/// [GlassTraitsOverrideData] carries.
///
/// See also:
///
///  * [GlassAccessibilitySetting], one row, and its `wrap`.
abstract final class GlassAccessibilitySettings() {
  // What a test calls the Dynamic Type sizes, in the order
  // GlassTextRole.sizes lists them.
  static const _sizeNames = [
    'xSmall',
    'small',
    'medium',
    'Large',
    'xLarge',
    'xxLarge',
    'xxxLarge',
    'AX1',
    'AX2',
    'AX3',
    'AX4',
    'AX5',
  ];

  /// The eleven Dynamic Type sizes besides Large, from `xSmall` through
  /// `AX5`, each at the body text's size there over its size at Large
  /// ([GlassTextRole.body]).
  static final List<GlassAccessibilitySetting> textSizes = List.unmodifiable([
    for (final (index, size) in GlassTextRole.body.sizes.indexed)
      if (size != GlassTextRole.body.size)
        GlassAccessibilitySetting(
          name: _sizeNames[index],
          textScale: size / GlassTextRole.body.size,
        ),
  ]);

  /// One row per trait a [GlassTraitsOverrideData] carries, at the value
  /// opposite its default, then right to left.
  ///
  /// iOS counts Prefer Cross-Fade only under Reduce Motion, so the two motion
  /// rows are Reduce Motion with Prefer Cross-Fade off, then on. The Liquid
  /// Glass slider stands at Tinted, 1, the end opposite its default.
  static const List<GlassAccessibilitySetting> traits = [
    GlassAccessibilitySetting(
      name: 'dark',
      traits: GlassTraitsOverrideData(brightness: Brightness.dark),
    ),
    GlassAccessibilitySetting(
      name: 'elevated',
      traits: GlassTraitsOverrideData(
        interfaceLevel: GlassInterfaceLevel.elevated,
      ),
    ),
    GlassAccessibilitySetting(
      name: 'Increase Contrast',
      traits: GlassTraitsOverrideData(highContrast: true),
    ),
    GlassAccessibilitySetting(
      name: 'Bold Text',
      traits: GlassTraitsOverrideData(boldText: true),
    ),
    GlassAccessibilitySetting(
      name: 'On/Off Labels',
      traits: GlassTraitsOverrideData(onOffSwitchLabels: true),
    ),
    GlassAccessibilitySetting(
      name: 'Reduce Motion',
      traits: GlassTraitsOverrideData(
        reduceMotion: true,
        prefersCrossFade: false,
      ),
    ),
    GlassAccessibilitySetting(
      name: 'Prefer Cross-Fade',
      traits: GlassTraitsOverrideData(
        reduceMotion: true,
        prefersCrossFade: true,
      ),
    ),
    GlassAccessibilitySetting(
      name: 'Reduce Transparency',
      traits: GlassTraitsOverrideData(reduceTransparency: true),
    ),
    GlassAccessibilitySetting(
      name: 'Button Shapes',
      traits: GlassTraitsOverrideData(showBorders: true),
    ),
    GlassAccessibilitySetting(
      name: 'Reduce Highlighting',
      traits: GlassTraitsOverrideData(reduceHighlighting: true),
    ),
    GlassAccessibilitySetting(
      name: 'Tinted glass',
      traits: GlassTraitsOverrideData(glassSliderPosition: 1),
    ),
    GlassAccessibilitySetting(
      name: 'reduced resource usage',
      traits: GlassTraitsOverrideData(prefersReducedResourceUsage: true),
    ),
    GlassAccessibilitySetting(
      name: 'right to left',
      direction: TextDirection.rtl,
    ),
  ];

  /// [textSizes] and [traits], then the settings that crowd a screen most
  /// at once: `AX5`, Bold Text, Increase Contrast, dark and right to left.
  static final List<GlassAccessibilitySetting> all = List.unmodifiable([
    ...textSizes,
    ...traits,
    GlassAccessibilitySetting(
      name: 'AX5 bold dark right to left',
      textScale: textSizes.last.textScale,
      direction: TextDirection.rtl,
      traits: const GlassTraitsOverrideData(
        brightness: Brightness.dark,
        highContrast: true,
        boldText: true,
      ),
    ),
  ]);
}

class const _AccessibilitySettingScope({
  required final GlassAccessibilitySetting setting,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final media =
        MediaQuery.maybeOf(context) ??
        MediaQueryData.fromView(View.of(context));
    return MediaQuery(
      data: media.copyWith(textScaler: TextScaler.linear(setting.textScale)),
      child: Directionality(
        textDirection: setting.direction,
        child: GlassTraitsOverride(data: setting.traits, child: child),
      ),
    );
  }
}
