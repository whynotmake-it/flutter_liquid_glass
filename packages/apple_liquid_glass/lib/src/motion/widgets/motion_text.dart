import 'package:apple_liquid_glass/src/motion/widgets/follow.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Displays [data] in a live [ValueListenable<TextStyle>] by updating the
/// underlying `RenderParagraph` directly, without rebuilding any widgets per
/// frame.
///
/// It draws whatever style the listenable holds, such as a
/// `MotionValue<TextStyle>` on `TextStyleMotionConverter`, whose doc says
/// which fields move. Under a muted `TickerMode` it stops listening until
/// re-enabled.
///
/// See also:
///
///  * `TextStyleMotionConverter`, which moves a style on springs.
///  * `MotionNumericText`, which rolls the digits of a number.
///  * [AnimatedDefaultTextStyle], which rebuilds as the style moves.
class const MotionText(
  /// The text string to display.
  final String data, {

  /// The live text style listenable; merged over the ambient
  /// [DefaultTextStyle].
  required final ValueListenable<TextStyle> style,

  /// How the text is aligned horizontally; the ambient [DefaultTextStyle]'s
  /// when null.
  final TextAlign? textAlign,

  /// The directionality of the text; defaults to [Directionality.of].
  final TextDirection? textDirection,

  /// Whether the text breaks at soft line breaks; the ambient
  /// [DefaultTextStyle]'s when null.
  final bool? softWrap,

  /// How visual overflow is handled; the ambient [DefaultTextStyle]'s when
  /// null.
  final TextOverflow? overflow,

  /// The most lines the text spans; the ambient [DefaultTextStyle]'s when
  /// null.
  final int? maxLines,

  /// The locale for font selection; [Localizations.maybeLocaleOf] when
  /// null.
  final Locale? locale,

  /// Optional text scaling strategy; defaults to [MediaQuery.textScalerOf].
  final TextScaler? textScaler,

  /// Optional alternative semantics label for screen readers.
  final String? semanticsLabel,
  super.key,
}) extends LeafRenderObjectWidget {
  /// Creates an animated text widget driven by [style].
  this;

  @override
  RenderObject createRenderObject(BuildContext context) {
    final ambient = _ambient(context);
    return _RenderMotionText(
      data: data,
      styleListenable: style,
      defaultStyle: ambient.style,
      textAlign: ambient.textAlign,
      textDirection: ambient.direction,
      softWrap: ambient.softWrap,
      overflow: ambient.overflow,
      maxLines: ambient.maxLines,
      locale: ambient.locale,
      textScaler: ambient.scaler,
      semanticsLabel: semanticsLabel,
    )..following = ambient.following;
  }

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    final ambient = _ambient(context);
    (renderObject as _RenderMotionText)
      ..textAlign = ambient.textAlign
      ..textDirection = ambient.direction
      ..softWrap = ambient.softWrap
      ..overflow = ambient.overflow
      ..maxLines = ambient.maxLines
      ..locale = ambient.locale
      ..textScaler = ambient.scaler
      ..update(
        data: data,
        styleListenable: style,
        defaultStyle: ambient.style,
        semanticsLabel: semanticsLabel,
        following: ambient.following,
      );
  }

  _Ambient _ambient(BuildContext context) {
    final defaults = DefaultTextStyle.of(context);
    return (
      style: defaults.style,
      textAlign: textAlign ?? defaults.textAlign ?? TextAlign.start,
      direction: textDirection ?? Directionality.of(context),
      softWrap: softWrap ?? defaults.softWrap,
      overflow: overflow ?? defaults.overflow,
      maxLines: maxLines ?? defaults.maxLines,
      locale: locale ?? Localizations.maybeLocaleOf(context),
      scaler: textScaler ?? MediaQuery.textScalerOf(context),
      following: followsMotion(context),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('data', data))
      ..add(DiagnosticsProperty<ValueListenable<TextStyle>>('style', style))
      ..add(EnumProperty<TextAlign>('textAlign', textAlign, defaultValue: null))
      ..add(
        EnumProperty<TextDirection>(
          'textDirection',
          textDirection,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>('softWrap', softWrap, defaultValue: null),
      )
      ..add(
        EnumProperty<TextOverflow>('overflow', overflow, defaultValue: null),
      )
      ..add(IntProperty('maxLines', maxLines, defaultValue: null))
      ..add(DiagnosticsProperty<Locale>('locale', locale, defaultValue: null))
      ..add(
        DiagnosticsProperty<TextScaler>(
          'textScaler',
          textScaler,
          defaultValue: null,
        ),
      )
      ..add(
        StringProperty('semanticsLabel', semanticsLabel, defaultValue: null),
      );
  }
}

typedef _Ambient = ({
  TextStyle style,
  TextAlign textAlign,
  TextDirection direction,
  bool softWrap,
  TextOverflow overflow,
  int? maxLines,
  Locale? locale,
  TextScaler scaler,
  bool following,
});

final class _RenderMotionText({
  required var String _data,
  required var ValueListenable<TextStyle> _styleListenable,
  required var TextStyle _defaultStyle,
  required super.textAlign,
  required super.textDirection,
  required super.softWrap,
  required super.overflow,
  required super.maxLines,
  required super.locale,
  required super.textScaler,
  required var String? _semanticsLabel,
}) extends RenderParagraph with RenderMotionFollowMixin {
  this
    : super(
        TextSpan(
          text: _data,
          style: _defaultStyle.merge(_styleListenable.value),
          semanticsLabel: _semanticsLabel,
        ),
      ) {
    motionFollow.hear([(_styleListenable, _syncSpan)]);
  }

  void update({
    required String data,
    required ValueListenable<TextStyle> styleListenable,
    required TextStyle defaultStyle,
    required String? semanticsLabel,
    required bool following,
  }) {
    var spanChanged = false;
    if (data != _data) {
      _data = data;
      spanChanged = true;
    }
    if (defaultStyle != _defaultStyle) {
      _defaultStyle = defaultStyle;
      spanChanged = true;
    }
    if (semanticsLabel != _semanticsLabel) {
      _semanticsLabel = semanticsLabel;
      spanChanged = true;
    }
    if (!identical(styleListenable, _styleListenable)) {
      _styleListenable = styleListenable;
      motionFollow.hear([(styleListenable, _syncSpan)]);
      spanChanged = true;
    }
    if (spanChanged) _syncSpan();
    motionFollow.following = following;
  }

  void _syncSpan() {
    text = TextSpan(
      text: _data,
      style: _defaultStyle.merge(_styleListenable.value),
      semanticsLabel: _semanticsLabel,
    );
  }
}
