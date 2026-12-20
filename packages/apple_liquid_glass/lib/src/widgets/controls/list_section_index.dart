import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/src/raw/section_index.dart';
import 'package:apple_liquid_glass/src/widgets/controls/list.dart';
import 'package:apple_liquid_glass/src/widgets/controls/list_style.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/widgets/controls/list_section_index.style.g.dart';

/// The look of a [GlassSectionIndex]; a null field leaves it to the theme's
/// style, then the default.
///
/// UIKit: `UITableView`'s `sectionIndexColor`, `sectionIndexBackgroundColor`
/// and `sectionIndexTrackingBackgroundColor`.
///
/// See also:
///
///  * [GlassSectionIndex], the index it styles.
///  * [GlassThemeData.styles], where a theme keeps one.
@immutable
class const GlassSectionIndexStyle({
  /// The titles' color (UIKit `sectionIndexColor`); the theme's tint by
  /// default.
  final Color? foregroundColor,

  /// What fills the strip behind the titles, by state: at rest (UIKit
  /// `sectionIndexBackgroundColor`) and pressed while a finger is on it
  /// (`sectionIndexTrackingBackgroundColor`); nothing by default.
  ///
  /// Measured on the iOS 27.2 simulator: UIKit fills the whole strip, square
  /// (list API passport, "Index glyphs and scrubbing").
  final WidgetStateProperty<Color?>? backgroundColor,

  /// The titles' text: 11 points, semibold, by default, at every text size.
  final TextStyle? textStyle,

  /// The ring inside the strip focused from the keyboard; null derives it
  /// from [foregroundColor], and a transparent color draws none.
  final Color? focusColor,

  /// What a mouse over the strip fills it with; null for none, as UIKit's
  /// index draws nothing behind its titles by default.
  final Color? hoverColor,
}) extends GlassStyle<GlassSectionIndexStyle> with _$GlassSectionIndexStyle {
  /// Creates a style.
  this;
}

/// A strip of section titles along a list's trailing edge that a finger
/// taps or slides along to jump between sections.
///
/// UIKit: a table's `sectionIndexTitles(for:)`, a collection view list's
/// `indexTitles(for:)`. SwiftUI: `sectionIndexLabel(_:)` and
/// `listSectionIndexVisibility(_:)`. Flutter: none.
///
/// ```dart
/// GlassSectionIndex(
///   titles: letters,
///   layout: GlassListLayout.plain,
///   child: CustomScrollView(
///     slivers: [
///       for (final letter in letters)
///         GlassSliverListSection(
///           layout: GlassListLayout.plain,
///           header: Text(letter),
///           itemCount: contacts[letter]!.length,
///           itemBuilder: (context, i) => GlassListRow(
///             title: Text(contacts[letter]![i]),
///           ),
///         ),
///     ],
///   ),
/// )
/// ```
///
/// The strip stands over [child] at the trailing edge of the safe area, from
/// its top to its bottom, its titles 11 point semibold in the theme's tint,
/// 13.79 points apart around its middle, with no background, unless the
/// [style] or the theme's says otherwise. It is 15 points wide beside the
/// sections of a plain or grouped [layout] and 18.33 beside inset grouped
/// cards, and [child] sees its trailing padding grown by what of that width
/// the cards' margin does not already leave, so the sections end beside the
/// strip, as UIKit's inset grouped cards narrow beside its index.
///
/// A touch picks the title under it at once and a slide picks every title it
/// passes, each with the selection haptic: the index jumps to the section
/// [sectionForTitle] names, at once, putting its header at the top of the
/// safe area as UIKit does, and [onSelected] hears the title's index. The
/// sections are the `GlassSliverListSection`s, and an app's own
/// [GlassSectionIndexTarget]s, below the index; a lazy list's sections not
/// built yet land exactly too. Above the first title the finger keeps the
/// first, below the last the last; past the strip's ends it picks nothing
/// until it comes back, and lifting picks nothing more. Its touch, keys and
/// semantics are [RawGlassSectionIndex]'s.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the strip, its glyphs, the
/// titles 13.79 apart, the jump (list API passport, "Section index" and "Index
/// glyphs and scrubbing") and the 18.33 point strip beside an inset grouped
/// table's cards (diffable API passport, the table's section index). Fitted to
/// the iOS 27.2 simulator's touches: the letters picked 13.56 apart around the
/// same middle (list API passport, "Index glyphs and scrubbing"). Not
/// measured: the strip inside the safe area's trailing side in landscape. A
/// plain section's rows narrow beside the strip here, while UIKit keeps the
/// cells as wide as the table; a list longer than the strip is cut off, where
/// UIKit drops titles.
///
/// See also:
///
///  * [GlassSectionIndexStyle], its look.
///  * [RawGlassSectionIndex], its core.
///  * `GlassListSection` and `GlassSliverListSection`, the sections it jumps
///    between.
///  * `Scrollbar`, Flutter's way to scroll a long list.
class const GlassSectionIndex({
  /// The titles, one per section, in the list's order.
  required final List<String> titles,

  /// The list.
  required final Widget child,

  /// Called with the index of the title a touch picks, or null.
  final ValueChanged<int>? onSelected,

  /// The section a title jumps to, by the title's index; null jumps to the
  /// section of the same index.
  final int Function(int index)? sectionForTitle,

  /// The layout of the list's sections, which sets the strip's width and how
  /// far the sections end from the list's trailing edge.
  final GlassListLayout layout = GlassListLayout.plain,

  /// The look, over the theme's and the index's defaults.
  final GlassSectionIndexStyle? style,

  /// Where the index publishes its states, or null for its own.
  final WidgetStatesController? statesController,

  /// The index's focus node, or null for its own.
  final FocusNode? focusNode,

  /// What a screen reader calls the index, or null for
  /// [GlassLocalizations.sectionIndexLabel].
  final String? semanticLabel,
  super.key,
}) extends StatefulWidget {
  /// Shows [titles] beside [child].
  this;

  /// UIKit's index font, SF semibold 11, its own at every text size (list
  /// API passport, "Index glyphs and scrubbing").
  static const _text = TextStyle(fontSize: 11, fontWeight: FontWeight.w600);

  static GlassSectionIndexStyle _defaults(BuildContext context) =>
      GlassSectionIndexStyle(
        foregroundColor: GlassTheme.tintOf(context),
        textStyle: _text,
      );

  // UIKit's inset grouped cards end at the strip, 18.33 from the edge, not
  // 18.33 past their margin (diffable API passport, the table's index).
  static double _inset(BuildContext context, GlassListLayout layout) {
    final metrics = _metricsOf(layout);
    if (layout != GlassListLayout.insetGrouped) return metrics.width;
    final margin =
        GlassTheme.styleOf<GlassListStyle>(context)?.sectionMargin ??
        GlassListSection.margin;
    return math.max(0, metrics.width - margin);
  }

  static GlassSectionIndexMetrics _metricsOf(GlassListLayout layout) =>
      layout == GlassListLayout.insetGrouped
      ? GlassSectionIndexMetrics.insetGrouped
      : GlassSectionIndexMetrics.plain;

  @override
  State<GlassSectionIndex> createState() => _GlassSectionIndexState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<String>('titles', titles))
      ..add(ObjectFlagProperty<ValueChanged<int>>.has('onSelected', onSelected))
      ..add(
        ObjectFlagProperty<int Function(int)>.has(
          'sectionForTitle',
          sectionForTitle,
        ),
      )
      ..add(
        EnumProperty<GlassListLayout>(
          'layout',
          layout,
          defaultValue: GlassListLayout.plain,
        ),
      )
      ..add(
        DiagnosticsProperty<GlassSectionIndexStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      )
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

// One title builder per look: a build with an equal look then builds no
// title.
class _GlassSectionIndexState() extends State<GlassSectionIndex> {
  (TextStyle, GlassTextScale)? _titleLook;
  GlassSectionIndexTitleBuilder? _title;
  (WidgetStateProperty<Color?>?, Color?, Color?, Color)? _backgroundLook;
  GlassSectionIndexBuilder? _background;

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(
      context,
      widget.style,
      GlassSectionIndex._defaults(context),
    );
    final scale = GlassTextScale.fixed(context);
    final style = scale.resolve(
      look.textStyle!.copyWith(
        color: GlassDynamicColor.resolve(look.foregroundColor!, context),
      ),
    );
    if (_titleLook != (style, scale)) {
      _titleLook = (style, scale);
      _title = (context, details) => Text(
        details.title,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        textScaler: scale.scaler,
        style: style,
      );
    }
    final fill = look.backgroundColor;
    final background = (
      fill,
      look.focusColor,
      look.hoverColor,
      look.foregroundColor!,
    );
    if (background != _backgroundLook) {
      _backgroundLook = background;
      final (_, focusColor, hoverColor, tint) = background;
      _background = (context, details) => GlassHighlightPaint.held(
        heldStates: details.states,
        focusColor: focusColor,
        hoverColor: hoverColor ?? const Color(0x00000000),
        tint: tint,
        inside: true,
        child: switch (fill?.resolve(details.states)) {
          final color? => ColoredBox(
            color: GlassDynamicColor.resolve(color, context),
          ),
          null => const SizedBox.expand(),
        },
      );
    }
    final layout = widget.layout;
    return RawGlassSectionIndex(
      titles: widget.titles,
      onSelected: widget.onSelected,
      sectionForTitle: widget.sectionForTitle,
      metrics: GlassSectionIndex._metricsOf(layout),
      inset: GlassSectionIndex._inset(context, layout),
      statesController: widget.statesController,
      focusNode: widget.focusNode,
      semanticLabel: widget.semanticLabel,
      titleBuilder: _title,
      backgroundBuilder: _background,
      child: widget.child,
    );
  }
}
