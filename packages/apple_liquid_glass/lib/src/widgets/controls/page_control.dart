import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/surfaces/highlight.dart';
import 'package:apple_liquid_glass/src/widgets/controls/state_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassDynamicColor;
export 'package:apple_liquid_glass/raw.dart'
    show
        GlassPageControlBackground,
        GlassPageControlDetails,
        GlassPageControlTimer;

part 'package:apple_liquid_glass/src/widgets/controls/page_control.style.g.dart';

/// The look of a [GlassPageControl], like Flutter's `ButtonStyle`.
///
/// The indicator and platter colors resolve against the control's states
/// ([WidgetState.disabled] while it ignores input); a null leaves a field to
/// the theme's style, then the default.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the dot colors, the tints
/// UIKit gives its indicators, and the platter (page control passport,
/// "Recheck"). The platter is a flat color on every renderer where UIKit uses a
/// material: the pixel that material gave over a plain backdrop. The dots over
/// a dark platter under Increase Contrast are not measured.
///
/// See also:
///
///  * [GlassPageControl], the control it styles.
///  * [RawGlassPageControl], its core.
@immutable
class const GlassPageControlStyle({
  /// The dots of the other pages (UIKit `pageIndicatorTintColor`).
  final WidgetStateProperty<Color?>? pageIndicatorColor,

  /// The dot of the current page and a progress's fill (UIKit
  /// `currentPageIndicatorTintColor`).
  final WidgetStateProperty<Color?>? currentPageIndicatorColor,

  /// The platter behind the dots.
  final WidgetStateProperty<Color?>? platterColor,

  /// The dots of the other pages over the platter.
  final WidgetStateProperty<Color?>? platterIndicatorColor,

  /// The ring around a control focused from the keyboard; null derives it
  /// from systemBlue as Flutter's Cupertino controls do, and a transparent
  /// color draws none.
  final Color? focusColor,

  /// What a mouse over the control fills under its dots; null for the
  /// platter at half strength, and a transparent color shows none.
  final Color? hoverColor,

  /// Builds the control in place of its default look, which then ignores the
  /// other fields.
  ///
  /// Null leaves it to the theme's builder, then the default look.
  final GlassPageControlBuilder? builder,
}) extends GlassStyle<GlassPageControlStyle> with _$GlassPageControlStyle {
  /// Creates a style.
  this;
}

/// A page control that looks and steps like iOS 27's `UIPageControl`.
///
/// UIKit: `UIPageControl`. SwiftUI: the page style of a `TabView`.
/// Flutter: none.
///
/// Dots for [count] pages, the current one opaque; with [progress] the
/// current indicator is a capsule whose fill shows how far the page has
/// progressed. Its motion and input are [RawGlassPageControl]'s. A
/// disabled control looks like an enabled one and ignores input, as
/// UIKit's does.
///
/// Focused from the keyboard it draws Flutter's Cupertino focus ring
/// around its capsule, and a mouse over it shows the platter at half
/// strength (the rule of the glass controls; an approximation, not
/// measured).
///
/// Fidelity. Measured on the iOS 27.2 simulator: the sizes and the default dot
/// and platter colors (page control passport, "Recheck"). Measured on an iPhone
/// 16 Pro: the disabled look (page control passport, "Disabled").
///
/// See also:
///
///  * [RawGlassPageControl], the core it is built on.
///  * [GlassPageControlStyle], its look.
///  * [GlassPageControlTimer], which turns its pages.
///  * `GlassPageView`, the pages it can count.
class const GlassPageControl({
  /// The number of pages.
  required final int count,

  /// The current page.
  required final int page,

  /// Called with the page the user picks; null disables the control.
  ///
  /// A control whose [page] does not follow returns to it.
  required final ValueChanged<int>? onChanged,

  /// How far the current page has progressed, 0 to 1, or null for plain
  /// dots.
  final double? progress,

  /// Turns the pages on a timer and shows its progress, which wins over
  /// [progress] where both are given; null for no timer.
  ///
  /// See [RawGlassPageControl.timer].
  final GlassPageControlTimer? timer,

  /// When the platter shows.
  final GlassPageControlBackground backgroundStyle =
      GlassPageControlBackground.automatic,

  /// The way the pages run from the first, or null for the reading direction.
  ///
  /// See [RawGlassPageControl.direction].
  final AxisDirection? direction,

  /// Whether a control of one page or none draws nothing, keeping its place,
  /// and takes no input; UIKit's default is false and SwiftUI's page style
  /// true.
  final bool hidesForSinglePage = false,

  /// Whether a finger that rests on the control scrubs through the pages.
  ///
  /// See [RawGlassPageControl.allowsContinuousInteraction].
  final bool allowsContinuousInteraction = true,

  /// The look, over the theme's and the control's defaults.
  final GlassPageControlStyle? style,

  /// What accessibility reads for the control.
  final String? semanticLabel,

  /// Formats the adjustable value from a one-based page and the page count;
  /// null reads "page n of count".
  ///
  /// An empty control has no value.
  final String Function(int page, int count)? semanticFormatterCallback,

  /// Where the control publishes its states, or null for its own.
  ///
  /// See [RawGlassPageControl.statesController].
  final WidgetStatesController? statesController,

  /// The control's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the control takes focus when it first appears.
  final bool autofocus = false,
  super.key,
}) extends StatelessWidget {
  /// Creates a page control of [count] pages showing [page].
  this;

  /// A style from plain colors; a null color leaves the field to the
  /// theme, then the default.
  static GlassPageControlStyle styleFrom({
    Color? pageIndicatorColor,
    Color? currentPageIndicatorColor,
    Color? platterColor,
    Color? platterIndicatorColor,
    Color? focusColor,
    Color? hoverColor,
    GlassPageControlBuilder? builder,
  }) => GlassPageControlStyle(
    pageIndicatorColor: GlassStyle.allOrNull(pageIndicatorColor),
    currentPageIndicatorColor: GlassStyle.allOrNull(currentPageIndicatorColor),
    platterColor: GlassStyle.allOrNull(platterColor),
    platterIndicatorColor: GlassStyle.allOrNull(platterIndicatorColor),
    focusColor: focusColor,
    hoverColor: hoverColor,
    builder: builder,
  );

  /// The dots but the current one by default; a raw page control's look
  /// that keeps the stock indicators takes it.
  static const defaultPageIndicatorColor =
      GlassDynamicColor.withBrightnessAndContrast(
        color: Color(0x73FFFFFF),
        darkColor: Color(0x73FFFFFF),
        highContrastColor: Color(0x8CFFFFFF),
        darkHighContrastColor: Color(0x8CFFFFFF),
      );

  /// The platter by default; a raw page control's look that keeps the stock
  /// indicators takes it.
  static const defaultPlatterColor = GlassDynamicColor.withBrightness(
    color: Color(0xFFF5F6F5),
    darkColor: Color(0xFF1F201F),
  );

  /// The dots on the platter by default; a raw page control's look that
  /// keeps the stock indicators takes it.
  static const defaultPlatterIndicatorColor =
      GlassDynamicColor.withBrightnessAndContrast(
        color: Color(0x40000000),
        darkColor: Color(0x40FFFFFF),
        highContrastColor: Color(0x73000000),
        darkHighContrastColor: Color(0x73FFFFFF),
      );

  /// The size of a control of [count] pages without a progress: 14 points of
  /// padding at either end around dots 9.67 across at the default text size, 8
  /// apart, 16 taller than a dot's box, as UIKit's `sizeForNumberOfPages` gives
  /// it; the dots' box follows the text size, 8.67 up to Medium, 11 at Extra
  /// Large, 12 from Extra Extra Large on.
  ///
  /// Measured on the iOS 27.2 simulator (page control passport, "Recheck").
  static Size sizeFor(int count, [GlassTextScale? scale]) =>
      PageControlMotion.sizeFor(
        count,
        indicatorSize: scale == null
            ? PageControlMotion.indicatorSizeFor(GlassTextRole.footnote.size)
            : PageControlMotion.indicatorSizeFor(
                GlassTextRole.footnote.sizeFor(scale.scaler),
              ),
      );

  @override
  Widget build(BuildContext context) {
    if (hidesForSinglePage && count <= 1) {
      final size = sizeFor(count);
      return SizedBox.fromSize(
        size: switch (direction) {
          AxisDirection.up || AxisDirection.down => size.flipped,
          _ => size,
        },
      );
    }
    final look = GlassTheme.resolveStyle(
      context,
      style,
      const GlassPageControlStyle(),
    );
    return RawGlassPageControl(
      count: count,
      page: page,
      onChanged: onChanged,
      progress: progress,
      timer: timer,
      backgroundStyle: backgroundStyle,
      direction: direction,
      allowsContinuousInteraction: allowsContinuousInteraction,
      semanticLabel: semanticLabel,
      semanticFormatterCallback: semanticFormatterCallback,
      statesController: statesController,
      focusNode: focusNode,
      autofocus: autofocus,
      builder:
          look.builder ??
          (context, details) => _defaultBody(context, details, look),
    );
  }

  Widget _defaultBody(
    BuildContext context,
    GlassPageControlDetails details,
    GlassPageControlStyle look,
  ) {
    final color = StateColors(context, details.states);
    final platter = color(look.platterColor, defaultPlatterColor);
    final painted = GlassPageControlIndicators(
      details: details,
      pageIndicatorColor: color(
        look.pageIndicatorColor,
        defaultPageIndicatorColor,
      ),
      currentPageIndicatorColor: color(
        look.currentPageIndicatorColor,
        const Color(0xFFFFFFFF),
      ),
      platterColor: platter,
      platterIndicatorColor: color(
        look.platterIndicatorColor,
        defaultPlatterIndicatorColor,
      ),
    );
    final states = details.statesListenable;
    if (states == null) return painted;
    return GlassHighlightPaint(
      states: states,
      focusColor: look.focusColor,
      hoverColor: look.hoverColor ?? GlassHighlights.hoverFillOf(platter),
      child: painted,
    );
  }
}

/// The indicators of a glass page control, a part of its look a raw page
/// control's builder may keep: the dots where the control's motion puts
/// them, the current page's in [currentPageIndicatorColor] or filling with
/// its progress, and the platter behind them as it shows, its dots turning
/// to [platterIndicatorColor].
///
/// It fills the control's box.
///
/// See also:
///
///  * [RawGlassPageControl], whose builder may keep it.
///  * [GlassPageControl], which draws it.
class const GlassPageControlIndicators({
  /// The page control, as its raw core describes it.
  required final GlassPageControlDetails details,

  /// The dots but the current one, resolved.
  required final Color pageIndicatorColor,

  /// The platter, resolved.
  required final Color platterColor,

  /// The dots on the platter, resolved.
  required final Color platterIndicatorColor,

  /// The current page's dot and a progress's fill, resolved.
  final Color currentPageIndicatorColor = const Color(0xFFFFFFFF),
  super.key,
}) extends StatelessWidget {
  /// Draws the indicators of the page control [details] describes.
  this;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PageControlPainter(
      pose: details.pose,
      progress: details.progress,
      pageIndicator: pageIndicatorColor,
      currentPageIndicator: currentPageIndicatorColor,
      platterColor: platterColor,
      platterIndicator: platterIndicatorColor,
    ),
  );
}

class _PageControlPainter({
  required final ValueListenable<GlassPageControlPose> pose,
  required final double? progress,
  required final Color pageIndicator,
  required final Color currentPageIndicator,
  required final Color platterColor,
  required final Color platterIndicator,
}) extends CustomPainter {
  this : super(repaint: pose);

  @override
  void paint(Canvas canvas, Size size) {
    final frame = pose.value;
    final shown = frame.platter;
    if (shown > 0) {
      final paint = Paint();
      paint.color = platterColor.withValues(alpha: platterColor.a * shown);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.shortestSide / 2),
        ),
        paint,
      );
    }
    final other = Color.lerp(pageIndicator, platterIndicator, shown)!;
    for (var i = 0; i < frame.indicators.length; i++) {
      final rect = frame.indicators[i];
      final radius = Radius.circular(rect.shortestSide / 2);
      final base = Paint();
      base.color = progress == null && i == frame.page
          ? currentPageIndicator
          : other;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), base);
      final fill = progress == null ? 0.0 : frame.fills[i];
      if (fill <= 0) continue;
      final fraction = i == frame.page
          ? (frame.progress ?? progress ?? 0)
          : 1.0;
      final across = rect.shortestSide;
      final along = across + (rect.longestSide - across) * fraction.clamp(0, 1);
      final paint = Paint();
      paint.color = currentPageIndicator.withValues(
        alpha: currentPageIndicator.a * fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(switch (frame.direction) {
          AxisDirection.right => Rect.fromLTWH(
            rect.left,
            rect.top,
            along,
            across,
          ),
          AxisDirection.left => Rect.fromLTWH(
            rect.right - along,
            rect.top,
            along,
            across,
          ),
          AxisDirection.down => Rect.fromLTWH(
            rect.left,
            rect.top,
            across,
            along,
          ),
          AxisDirection.up => Rect.fromLTWH(
            rect.left,
            rect.bottom - along,
            across,
            along,
          ),
        }, radius),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PageControlPainter oldDelegate) =>
      oldDelegate.pose != pose ||
      oldDelegate.progress != progress ||
      oldDelegate.pageIndicator != pageIndicator ||
      oldDelegate.currentPageIndicator != currentPageIndicator ||
      oldDelegate.platterColor != platterColor ||
      oldDelegate.platterIndicator != platterIndicator;
}
