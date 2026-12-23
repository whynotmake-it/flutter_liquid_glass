import 'package:apple_liquid_glass/src/foundation/colors.dart';
import 'package:apple_liquid_glass/src/foundation/theme.dart';
import 'package:apple_liquid_glass/src/foundation/traits.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/foundation/typography.style.g.dart';

/// Apple's Dynamic Type text styles, each on its own size curve.
///
/// UIKit: `UIFont.TextStyle`. SwiftUI: `Font.TextStyle`.
///
/// The sizes, weights and line heights per text size setting, from extra
/// small through the five accessibility sizes, are iOS 27's and match
/// Apple's published Dynamic Type table.
///
/// Measured on the iOS 27.2 simulator (typography passport, "Text styles and
/// Dynamic Type").
enum GlassTextRole(
  /// The weight of the style.
  final FontWeight weight,

  /// The size at every text size setting, extra small to the largest
  /// accessibility size.
  final List<double> sizes,

  /// The height of one line at every text size setting, as [sizes] has them:
  /// what iOS 27 lays a single-line label of this style out to.
  final List<double> lineHeights,
) {
  /// UIKit's extra large title text style, bold.
  extraLargeTitle(
    FontWeight.w700,
    [
      33,
      34,
      35,
      36,
      38,
      40,
      42,
      44,
      46,
      48,
      50,
      52,
    ],
    [39.67, 40.67, 42, 43, 45.67, 48, 50.33, 52.67, 55, 57.33, 60, 62.33],
  ),

  /// UIKit's second extra large title text style, bold.
  extraLargeTitle2(
    FontWeight.w700,
    [
      25,
      26,
      27,
      28,
      30,
      32,
      34,
      36,
      38,
      40,
      42,
      44,
    ],
    [30, 31.33, 32.33, 33.67, 36, 38.33, 40.67, 43, 45.67, 48, 50.33, 52.67],
  ),

  /// UIKit's large title text style; a navigation bar's large title is
  /// bold.
  largeTitle(
    FontWeight.w400,
    [31, 32, 33, 34, 36, 38, 40, 44, 48, 52, 56, 60],
    [37, 38.33, 39.67, 40.67, 43, 45.67, 48, 52.67, 57.33, 62.33, 67, 71.67],
  ),

  /// A first-level title.
  title1(
    FontWeight.w400,
    [25, 26, 27, 28, 30, 32, 34, 38, 43, 48, 53, 58],
    [
      30,
      31.33,
      32.33,
      33.67,
      36,
      38.33,
      40.67,
      45.67,
      51.33,
      57.33,
      63.33,
      69.33,
    ],
  ),

  /// A second-level title.
  title2(
    FontWeight.w400,
    [19, 20, 21, 22, 24, 26, 28, 34, 39, 44, 50, 56],
    [23, 24, 25.33, 26.33, 28.67, 31.33, 33.67, 40.67, 46.67, 52.67, 60, 67],
  ),

  /// A third-level title.
  title3(
    FontWeight.w400,
    [17, 18, 19, 20, 22, 24, 26, 31, 37, 43, 49, 55],
    [20.33, 21.67, 23, 24, 26.33, 28.67, 31.33, 37, 44.33, 51.33, 58.67, 65.67],
  ),

  /// A heading.
  headline(
    FontWeight.w600,
    [14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53],
    [17, 18, 19.33, 20.33, 23, 25.33, 27.67, 33.67, 39.67, 48, 56.33, 63.33],
  ),

  /// Body text.
  body(
    FontWeight.w400,
    [14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53],
    [17, 18, 19.33, 20.33, 23, 25.33, 27.67, 33.67, 39.67, 48, 56.33, 63.33],
  ),

  /// A callout.
  callout(
    FontWeight.w400,
    [13, 14, 15, 16, 18, 20, 22, 26, 32, 38, 44, 51],
    [15.67, 17, 18, 19.33, 21.67, 24, 26.33, 31.33, 38.33, 45.67, 52.67, 61],
  ),

  /// A subheading.
  subheadline(
    FontWeight.w400,
    [
      12,
      13,
      14,
      15,
      17,
      19,
      21,
      25,
      30,
      36,
      42,
      49,
    ],
    [14.33, 15.67, 17, 18, 20.33, 23, 25.33, 30, 36, 43, 50.33, 58.67],
  ),

  /// A footnote.
  footnote(
    FontWeight.w400,
    [12, 12, 12, 13, 15, 17, 19, 23, 27, 33, 38, 44],
    [
      14.33,
      14.33,
      14.33,
      15.67,
      18,
      20.33,
      23,
      27.67,
      32.33,
      39.67,
      45.67,
      52.67,
    ],
  ),

  /// A standard caption.
  caption1(
    FontWeight.w400,
    [11, 11, 11, 12, 14, 16, 18, 22, 26, 32, 37, 43],
    [
      13.33,
      13.33,
      13.33,
      14.33,
      17,
      19.33,
      21.67,
      26.33,
      31.33,
      38.33,
      44.33,
      51.33,
    ],
  ),

  /// A small caption.
  caption2(
    FontWeight.w400,
    [11, 11, 11, 11, 13, 15, 17, 20, 24, 29, 34, 40],
    [13.33, 13.33, 13.33, 13.33, 15.67, 18, 20.33, 24, 28.67, 34.67, 40.67, 48],
  );

  // The settings of UIKit's text size, in the order the curves list them:
  // large is the default, extra extra extra large the last before the
  // accessibility sizes.
  static const int _large = 3;
  static const int _largestStandard = 6;

  /// The size at the default setting, large.
  double get size => sizes[_large];

  /// The height of one line at the default setting, large.
  double get lineHeight => lineHeights[_large];

  /// [lineHeight] as a multiple of [size], as [TextStyle.height] takes it:
  /// the system font's line box for text that keeps it.
  double get height => lineHeight / size;

  /// The style at the default setting.
  ///
  /// It carries no line height: text lays out to its font's own, as UIKit
  /// lays out a custom font. A component that keeps the system font's line
  /// box on Apple platforms whatever the font reads [lineHeightFor].
  TextStyle get style => TextStyle(fontSize: size, fontWeight: weight);

  /// The size this role takes where text is scaled by [scaler].
  ///
  /// The setting is read off the size [scaler] gives body text, the size
  /// iOS reports its text scale by, and placed on this role's own curve:
  /// a caption does not grow as fast as body text. Between settings the
  /// sizes interpolate linearly, and beyond the ends they continue the
  /// last step.
  double sizeFor(TextScaler scaler) => _at(sizes, _settingOf(scaler));

  /// The height of one line of this role where text is scaled by [scaler],
  /// read off the setting as [sizeFor] does.
  double lineHeightFor(TextScaler scaler) =>
      _at(lineHeights, _settingOf(scaler));

  // Where [scaler] puts body text on its curve: the setting, fractional
  // between two.
  static double _settingOf(TextScaler scaler) =>
      _position(body.sizes, _baseOf(scaler).scale(body.size));

  static double _position(List<double> curve, double value) {
    var i = 0;
    while (i < curve.length - 2 && value > curve[i + 1]) {
      i++;
    }
    final step = curve[i + 1] - curve[i];
    return i + (value - curve[i]) / step;
  }

  static double _at(List<double> curve, double position) {
    final i = position.floor().clamp(0, curve.length - 2);
    return curve[i] + (curve[i + 1] - curve[i]) * (position - i);
  }
}

/// Merges a [GlassTextRole] into the default text style of [child], scaled
/// on that role's own Dynamic Type curve.
///
/// Flutter: `DefaultTextStyle.merge`.
///
/// The role's style is the theme's ([GlassTheme.textStyleOf]): an app's
/// override of the role in [GlassThemeData.textTheme] applies.
///
/// Text below takes the role's size at the ambient text size setting
/// instead of Flutter's single linear scale; other sizes below scale by the
/// same factor. A nested one scales from the ambient setting, not from the
/// enclosing role, and a cap below it ([GlassTextScale.of] with a max, or
/// `MediaQuery.withClampedTextScaling`) caps the setting the role is read
/// at.
///
/// The role's style is resolved for the weight and size it ends with
/// ([GlassTextScale.resolve]), so a weight a `Text` below sets of its own
/// does not draw: give it as [style], with any size or color the text
/// takes.
///
/// See also:
///
///  * [GlassTextRole], the styles it applies.
///  * [GlassTextScale], the scale glass text draws at.
///  * [DefaultTextStyle], Flutter's, which it merges into.
class const GlassDefaultTextStyle({
  /// The text style.
  required final GlassTextRole role,

  /// The subtree the style applies to.
  required final Widget child,

  /// The site's own style, merged over the role's before it is resolved:
  /// the weight, size and color the text below takes.
  final TextStyle? style,

  /// The largest factor the text size setting scales the role by, or null
  /// for none.
  final double? maxTextScale,

  /// How the text below aligns.
  final TextAlign? textAlign,

  /// The most lines the text below takes.
  final int? maxLines,

  /// How the text below ends where it overflows.
  final TextOverflow? overflow,
  super.key,
}) extends StatelessWidget {
  /// Applies [role] to the text in [child].
  this;

  @override
  Widget build(BuildContext context) {
    final scale = GlassTextScale.of(context, max: maxTextScale, role: role);
    final merged = GlassTheme.textStyleOf(context, role).merge(style);
    return scale.apply(
      DefaultTextStyle.merge(
        style: scale.resolve(
          merged.copyWith(
            color: GlassDynamicColor.maybeResolve(merged.color, context),
          ),
        ),
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        child: child,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<GlassTextRole>('role', role))
      ..add(
        DiagnosticsProperty<TextStyle>('style', style, defaultValue: null),
      )
      ..add(DoubleProperty('maxTextScale', maxTextScale, defaultValue: null))
      ..add(
        EnumProperty<TextAlign>('textAlign', textAlign, defaultValue: null),
      )
      ..add(IntProperty('maxLines', maxLines, defaultValue: null))
      ..add(
        EnumProperty<TextOverflow>('overflow', overflow, defaultValue: null),
      );
  }
}

// The scaler of the text size setting under a role's curve.
TextScaler _baseOf(TextScaler scaler) =>
    scaler is _RoleTextScaler ? scaler.base : scaler;

@immutable
final class const _RoleTextScaler._(
  final TextScaler base,
  final GlassTextRole role,
  final double factor,
) extends TextScaler {
  factory _RoleTextScaler(TextScaler base, GlassTextRole role) =>
      _RoleTextScaler._(base, role, role.sizeFor(base) / role.size);

  @override
  double scale(double fontSize) => fontSize * factor;

  @override
  double get textScaleFactor => factor;

  @override
  TextScaler clamp({
    double minScaleFactor = 0,
    double maxScaleFactor = double.infinity,
  }) => _RoleTextScaler(
    base.clamp(minScaleFactor: minScaleFactor, maxScaleFactor: maxScaleFactor),
    role,
  );

  @override
  bool operator ==(Object other) =>
      other is _RoleTextScaler && other.base == base && other.role == role;

  @override
  int get hashCode => Object.hash(base, role);

  @override
  String toString() => '$base on the ${role.name} curve';
}

/// The size of a text laid out at a [GlassTextScale] and the number of lines
/// it takes ([GlassTextScale.measure], [GlassTextScale.measureSpan]).
@immutable
final class const GlassTextMeasure({
  /// The size of the laid out text.
  required final Size size,

  /// The number of lines the text takes.
  required final int lines,
}) with Diagnosticable {
  /// Creates a measure.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassTextMeasure && other.size == size && other.lines == lines;

  @override
  int get hashCode => Object.hash(size, lines);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Size>('size', size))
      ..add(IntProperty('lines', lines));
  }
}

/// The text scale glass text draws at, and the one way glass widgets
/// resolve, measure and scale text at it.
///
/// UIKit: `maximumContentSizeCategory`. Flutter:
/// `MediaQuery.withClampedTextScaling`.
///
/// A widget takes its scale once, resolves the styles it draws with
/// [resolve], measures with [measure] and draws below [apply], so the size
/// it measures, and the size the optical size axis is cut for, is the size
/// its text is drawn at.
///
/// A cap applies to the text size setting, as iOS caps a view's content
/// size category: text under a [GlassDefaultTextStyle] takes its role's
/// size at the capped setting, so a role whose curve is steeper than body
/// text's grows past the cap's factor (a caption 2 under a cap of 1.25 is
/// about 1.39 times its default size).
///
/// See also:
///
///  * [GlassTextRole], whose sizes follow the text size setting.
///  * [GlassDefaultTextStyle], which scales text on a role's curve.
///  * [TextScaler], the scale it holds.
@immutable
final class const GlassTextScale._(
  /// How text sizes scale.
  final TextScaler scaler,
  final String? _fontFamily,
  final bool _boldText,
  final bool _unbolds,
  final double _defaultSize,
) {
  /// The scale at [context], with the text size setting kept between [min]
  /// and [max] times the default setting's body size when they are given.
  ///
  /// With a [role], the scale of that role's text: its sizes grow on the
  /// role's own curve ([GlassTextRole.sizeFor]), as text under a
  /// [GlassDefaultTextStyle] of the role does, so a component that
  /// resolves, measures and draws a role's text at it draws the size it
  /// measured.
  factory GlassTextScale.of(
    BuildContext context, {
    double? min,
    double? max,
    GlassTextRole? role,
  }) {
    final ambient = MediaQuery.textScalerOf(context);
    final capped = min == null && max == null
        ? ambient
        : ambient.clamp(
            minScaleFactor: min ?? 0,
            maxScaleFactor: max ?? double.infinity,
          );
    if (role == null) return GlassTextScale._at(context, capped);
    return GlassTextScale._at(context, _RoleTextScaler(_baseOf(capped), role));
  }

  /// Text at its own size whatever the text size setting, as a calendar's
  /// day numbers or a badge's count.
  ///
  /// It still turns bold under Bold Text unless [followsBoldText] is false,
  /// as for a segmented control's labels, which iOS draws the same under
  /// either setting.
  factory GlassTextScale.fixed(
    BuildContext context, {
    bool followsBoldText = true,
  }) => GlassTextScale._at(
    context,
    TextScaler.noScaling,
    followsBoldText: followsBoldText,
  );

  factory GlassTextScale._at(
    BuildContext context,
    TextScaler scaler, {
    bool followsBoldText = true,
  }) => GlassTextScale._(
    scaler,
    GlassTheme.fontFamilyOf(context),
    followsBoldText && GlassTraits.of(context).boldText,
    !followsBoldText,
    DefaultTextStyle.of(context).style.fontSize ?? kDefaultFontSize,
  );

  /// Whether the text size setting is one of the five accessibility sizes,
  /// where body text is drawn larger than at the largest standard setting,
  /// 23 points.
  ///
  /// UIKit: `UIContentSizeCategory.isAccessibilityCategory`.
  bool get isAccessibilitySize {
    const body = GlassTextRole.body;
    return _baseOf(scaler).scale(body.size) >
        body.sizes[GlassTextRole._largestStandard] + _sizeTolerance;
  }

  // What floating point leaves of a scale that draws body text at exactly
  // a setting's size.
  static const double _sizeTolerance = 1e-3;

  /// [style] as glass widgets draw it at this scale: in the theme's font,
  /// and, for the system font on Apple platforms, with what CoreText
  /// applies to it by itself and Flutter does not.
  ///
  /// That is the optical size axis (`opsz`, the drawn point size), SF's
  /// weight axis values (`wght` 510 for medium, 590 for semibold, 860 for
  /// heavy, 1000 for black) and SF Pro's size-dependent tracking, all at
  /// the size [scaler] draws. Under Bold Text each weight is drawn two
  /// steps heavier, as iOS 27 draws its text styles: regular as semibold,
  /// medium as bold, semibold as heavy, bold as black. The weight axis wins
  /// over the bold weight Flutter's `Text` merges in under Bold Text, so
  /// glass text takes these weights and other text keeps Flutter's bold.
  ///
  /// Measured on iOS 27, on an iPhone and the simulator alike; the Bold Text
  /// weights on the iOS 27.2 simulator (typography passport, "Spec" and "Text
  /// styles and Dynamic Type").
  TextStyle resolve(TextStyle style) {
    final family = _fontFamily;
    final themed = style.fontFamily == null && family != null
        ? style.copyWith(fontFamily: family)
        : style;
    if (!_appleSystemFont || !_isSystemFamily(themed.fontFamily)) return themed;
    final drawn = scaler.scale(themed.fontSize ?? _defaultSize);
    final weight = themed.fontWeight ?? FontWeight.w400;
    final wght = _weightAxis(_boldText ? _bolder(weight) : weight);
    return themed.copyWith(
      letterSpacing: themed.letterSpacing ?? glassTracking(drawn),
      fontVariations:
          themed.fontVariations ??
          [
            FontVariation('opsz', drawn),
            if (wght != null) FontVariation('wght', wght),
          ],
    );
  }

  /// The size of [text] in [style], resolved as [resolve] does, laid out at
  /// this scale within [maxWidth], and the number of lines it takes.
  GlassTextMeasure measure(
    String text,
    TextStyle style, {
    required TextDirection textDirection,
    int? maxLines,
    double maxWidth = double.infinity,
  }) => measureSpan(
    TextSpan(text: text),
    style,
    textDirection: textDirection,
    maxLines: maxLines,
    maxWidth: maxWidth,
  );

  /// The size of [span] under [style], resolved as [resolve] does, laid out
  /// at this scale within [maxWidth], and the number of lines it takes: a
  /// `Text.rich` label measured as it draws.
  ///
  /// The span holds text alone; a [PlaceholderSpan] has no size to lay out.
  GlassTextMeasure measureSpan(
    InlineSpan span,
    TextStyle style, {
    required TextDirection textDirection,
    int? maxLines,
    double maxWidth = double.infinity,
  }) {
    assert(
      span.visitChildren((child) => child is! PlaceholderSpan),
      'measureSpan lays out text alone, not a PlaceholderSpan.',
    );
    final painter = TextPainter(
      text: TextSpan(style: resolve(style), children: [span]),
      textDirection: textDirection,
      textScaler: scaler,
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth);
    final measured = GlassTextMeasure(
      size: painter.size,
      lines: painter.computeLineMetrics().length,
    );
    painter.dispose();
    return measured;
  }

  /// [child] with its text drawn at this scale, and without Bold Text when
  /// the scale does not follow it.
  Widget apply(Widget child) =>
      _Scaled(scaler: scaler, unbolds: _unbolds, child: child);

  @override
  bool operator ==(Object other) =>
      other is GlassTextScale &&
      other.scaler == scaler &&
      other._fontFamily == _fontFamily &&
      other._boldText == _boldText &&
      other._unbolds == _unbolds &&
      other._defaultSize == _defaultSize;

  @override
  int get hashCode =>
      Object.hash(scaler, _fontFamily, _boldText, _unbolds, _defaultSize);

  @override
  String toString() =>
      'GlassTextScale(scaler: $scaler, fontFamily: $_fontFamily, '
      'boldText: $_boldText, unbolds: $_unbolds, defaultSize: $_defaultSize)';
}

class const _Scaled({
  required final TextScaler scaler,
  required final bool unbolds,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: scaler, boldText: unbolds ? false : null),
    child: child,
  );
}

bool get _appleSystemFont =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS);

bool _isSystemFamily(String? family) => switch (family) {
  null || '.AppleSystemUIFont' || 'CupertinoSystemText' => true,
  _ => false,
};

double? _weightAxis(FontWeight weight) => switch (weight) {
  FontWeight.w400 => 400,
  FontWeight.w500 => 510,
  FontWeight.w600 => 590,
  FontWeight.w700 => 700,
  FontWeight.w800 => 860,
  FontWeight.w900 => 1000,
  _ => null,
};

FontWeight _bolder(FontWeight weight) {
  final target = (weight.value + 200).clamp(100, 900);
  return FontWeight.values.lastWhere((w) => w.value <= target);
}

/// SF Pro's tracking at [size], in logical pixels per glyph.
///
/// Linear between measured sizes, 0 from 80 pt up, the 6 pt value below 6 pt.
///
/// Measured on iOS 27 as the advance CoreText gives the system font at [size]
/// minus the advance of the same instance without tracking; it matches Apple's
/// published SF Pro tracking table (17 pt -0.43, 13 pt -0.08, 12 pt 0, 28 pt
/// +0.38) (typography passport, "Spec").
@internal
double glassTracking(double size) {
  const table = _tracking;
  if (size <= table.first.$1) return table.first.$2;
  if (size >= table.last.$1) return table.last.$2;
  var i = 1;
  while (size > table[i].$1) {
    i++;
  }
  final (s0, t0) = table[i - 1];
  final (s1, t1) = table[i];
  return t0 + (t1 - t0) * (size - s0) / (s1 - s0);
}

const List<(double, double)> _tracking = [
  (6, 0.240),
  (7, 0.228),
  (8, 0.203),
  (9, 0.167),
  (10, 0.117),
  (11, 0.064),
  (12, 0),
  (13, -0.076),
  (14, -0.150),
  (15, -0.234),
  (16, -0.313),
  (17, -0.431),
  (18, -0.440),
  (19, -0.446),
  (20, -0.449),
  (21, -0.359),
  (22, -0.258),
  (23, -0.101),
  (24, 0.070),
  (25, 0.135),
  (26, 0.216),
  (27, 0.290),
  (28, 0.383),
  (29, 0.382),
  (30, 0.395),
  (31, 0.393),
  (32, 0.407),
  (33, 0.387),
  (34, 0.382),
  (35, 0.376),
  (36, 0.369),
  (37, 0.361),
  (38, 0.372),
  (39, 0.362),
  (40, 0.371),
  (44, 0.365),
  (48, 0.352),
  (56, 0.301),
  (64, 0.219),
  (72, 0.105),
  (80, 0),
];

/// The app's overrides of the text styles, one per [GlassTextRole]; a null
/// role keeps the system's.
///
/// Flutter: `TextTheme`, with UIKit's text styles for its slots. An
/// override is merged over its role's style at the default size, and drawn
/// on the role's own Dynamic Type curve, as UIKit scales a custom font with
/// `UIFontMetrics(forTextStyle:).scaledFont(for:)`: a footnote in an app's
/// font still grows as a footnote. A role's `fontFamily` wins over
/// [GlassThemeData.fontFamily], which wins over the system font.
///
/// A component's own text style (`GlassButtonStyle.textStyle` and the like)
/// merges over its role's, so it wins over this theme.
///
/// See also:
///
///  * [GlassTheme.textStyleOf], the style of a role at a place.
///  * [GlassTextRole], the roles and their sizes.
@immutable
final class const GlassTextTheme({
  /// The extra large title, in place of [GlassTextRole.extraLargeTitle]'s.
  final TextStyle? extraLargeTitle,

  /// The second extra large title.
  final TextStyle? extraLargeTitle2,

  /// The large title.
  final TextStyle? largeTitle,

  /// The first level title.
  final TextStyle? title1,

  /// The second level title.
  final TextStyle? title2,

  /// The third level title.
  final TextStyle? title3,

  /// Headings.
  final TextStyle? headline,

  /// Body text.
  final TextStyle? body,

  /// Callouts.
  final TextStyle? callout,

  /// Subheadings.
  final TextStyle? subheadline,

  /// Footnotes.
  final TextStyle? footnote,

  /// Standard captions.
  final TextStyle? caption1,

  /// Small captions.
  final TextStyle? caption2,
}) with Diagnosticable, _$GlassTextTheme {
  /// Creates a text theme; every role defaults to the system's.
  this;

  /// The text theme between [a] and [b] at [t].
  static GlassTextTheme? lerp(
    GlassTextTheme? a,
    GlassTextTheme? b,
    double t,
  ) => _$lerpGlassTextTheme(a, b, t);

  /// The override of [role], or null for the system's.
  TextStyle? operator [](GlassTextRole role) => switch (role) {
    GlassTextRole.extraLargeTitle => extraLargeTitle,
    GlassTextRole.extraLargeTitle2 => extraLargeTitle2,
    GlassTextRole.largeTitle => largeTitle,
    GlassTextRole.title1 => title1,
    GlassTextRole.title2 => title2,
    GlassTextRole.title3 => title3,
    GlassTextRole.headline => headline,
    GlassTextRole.body => body,
    GlassTextRole.callout => callout,
    GlassTextRole.subheadline => subheadline,
    GlassTextRole.footnote => footnote,
    GlassTextRole.caption1 => caption1,
    GlassTextRole.caption2 => caption2,
  };
}
