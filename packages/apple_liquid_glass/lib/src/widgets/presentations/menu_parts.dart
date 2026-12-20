import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_rows_marks.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_style.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassMenuMetrics;
export 'package:apple_liquid_glass/motion_laws.dart' show MenuPlaced;

/// Builds a row or a cell of a glass menu from [details]; it runs when the
/// menu builds its rows, not as the menu moves or its highlight slides.
typedef GlassMenuRowBuilder = Widget Function(
  BuildContext context,
  GlassMenuRowDetails details,
);

/// Builds a section's header of a glass menu from [details]; it runs when
/// the menu builds its rows.
typedef GlassMenuHeaderBuilder = Widget Function(
  BuildContext context,
  GlassMenuHeaderDetails details,
);

/// Builds the highlight of a glass menu's card from [details]; it runs when
/// the menu builds the card, not as the highlight slides.
typedef GlassMenuHighlightBuilder = Widget Function(
  BuildContext context,
  GlassMenuHighlightDetails details,
);

/// What a [GlassMenuRowBuilder] builds a menu's row or cell from.
///
/// The menu places what the builder returns at [element]'s frame and keeps
/// the row's semantics, its touch target and its keys around it: screen
/// readers read the entry, a touch or a key chooses it, whatever is drawn.
///
/// See also:
///
///  * [GlassMenuStyle.rowBuilder], which gets them.
///  * [GlassMenuRow], the default row, a part a builder may keep.
@immutable
final class const GlassMenuRowDetails({
  /// The entry the row draws: a [GlassMenuItem] or a [GlassSubmenu].
  ///
  /// A `GlassPopUpItem` arrives as the [GlassMenuItem] it draws as: its
  /// title, subtitle, glyph and whether it is enabled, checked where its
  /// value is the selection's; choosing it reports its value, so its
  /// [GlassMenuItem.onPressed] is null.
  required final GlassMenuEntry entry,

  /// The row as the menu laid it out: its kind (a row or a palette, small
  /// or medium cell), its frame and the columns of its mark, glyph and
  /// title from the leading edge.
  required final MenuPlaced element,

  /// Whether the row can be chosen.
  required final bool enabled,

  /// Whether the highlight shows on the row, as it moves under a finger,
  /// the keyboard or the pointer.
  ///
  /// The menu does not build the row again as it changes, so what follows
  /// it listens to it.
  required final ValueListenable<bool> highlighted,

  /// The layout of the menu's inside, grown with the text size.
  required final GlassMenuMetrics metrics,

  /// The direction the menu was laid out in; [element]'s columns run from
  /// its leading edge.
  required final TextDirection textDirection,

  /// The look the menu draws with: its own style over the theme's and the
  /// defaults, every field set.
  ///
  /// [GlassMenuRow] draws with it unless it is given a style of its own, so
  /// a builder set on the theme that keeps the part keeps each menu's
  /// colors.
  required final GlassMenuStyle style,
}) {
  /// Describes a row.
  this;
}

/// What a [GlassMenuHeaderBuilder] builds a menu section's header from.
///
/// The menu places what the builder returns at [element]'s frame and keeps
/// the header's semantics around it.
///
/// See also:
///
///  * [GlassMenuStyle.headerBuilder], which gets them.
///  * [GlassMenuSectionHeader], the default section header.
@immutable
final class const GlassMenuHeaderDetails({
  /// The header's text.
  required final String title,

  /// The header as the menu laid it out ([MenuPlacedKind.header]): its
  /// frame and the columns of its title from the leading edge.
  required final MenuPlaced element,

  /// The layout of the menu's inside, grown with the text size.
  required final GlassMenuMetrics metrics,

  /// The direction the menu was laid out in.
  required final TextDirection textDirection,

  /// The look the menu draws with: its own style over the theme's and the
  /// defaults, every field set.
  ///
  /// [GlassMenuSectionHeader] draws with it unless it is given a style of
  /// its own.
  required final GlassMenuStyle style,
}) {
  /// Describes a header.
  this;
}

/// What a [GlassMenuHighlightBuilder] builds a card's highlight from.
///
/// The builder's widget fills the card's content, under its rows.
///
/// See also:
///
///  * [GlassMenuStyle.highlightBuilder], which gets them.
///  * [GlassMenuHighlight], the default highlight.
@immutable
final class const GlassMenuHighlightDetails({
  /// Where the highlight shows in the card's content, with its corners, or
  /// null while it shows on no row: half the row's height round on a row,
  /// 12 points on a cell. It slides from row to row on the menu's highlight
  /// spring.
  ///
  /// The menu does not build the highlight again as it moves, so what
  /// follows it listens to it.
  required final ValueListenable<RRect?> rrect,

  /// The look the menu draws with: its own style over the theme's and the
  /// defaults, every field set.
  ///
  /// [GlassMenuHighlight] draws with it unless it is given a style of its
  /// own.
  required final GlassMenuStyle style,
}) {
  /// Describes a highlight.
  this;
}

/// The text of a menu's row in [role], scaled by the text size, in [base]
/// and [color].
@internal
Widget menuText(
  BuildContext context,
  String text,
  GlassTextRole role,
  TextStyle base,
  Color color, {
  int maxLines = 1,
  TextAlign? align,
}) {
  final scale = GlassTextScale.of(context, role: role);
  return Text(
    text,
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    textAlign: align,
    textScaler: scale.scaler,
    style: scale.resolve(base).copyWith(color: color),
  );
}

/// A glass menu's row or cell, the default look and a part a
/// [GlassMenuStyle.rowBuilder] may keep: the selection mark, the glyph, the
/// title and the subtitle of a row, and a submenu's chevron; or a palette,
/// small or medium cell's glyph and title.
///
/// It fills the frame it is given, which the menu gives it from
/// [GlassMenuRowDetails.element]. A disabled row is drawn in the disabled
/// color, a destructive one in the destructive color.
///
/// See also:
///
///  * [GlassMenuRowDetails], what it draws.
///  * [GlassMenuCheckmark], its selection mark.
class const GlassMenuRow({
  /// The row it draws.
  required final GlassMenuRowDetails details,

  /// The row's look in place of the menu's ([GlassMenuRowDetails.style]),
  /// over the theme's menu style and the defaults; null draws the menu's.
  final GlassMenuStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Creates the default row for [details].
  this;

  @override
  Widget build(BuildContext context) {
    final look = GlassMenuStyleInternal.resolve(
      context,
      style ?? details.style,
    );
    return switch (details.element.kind) {
      MenuPlacedKind.palette ||
      MenuPlacedKind.small ||
      MenuPlacedKind.medium => _cell(context, look),
      _ => _row(context, look),
    };
  }

  Color _colorOf(GlassMenuStyle look, {required bool destructive}) =>
      !details.enabled
      ? look.disabledColor!
      : destructive
      ? look.destructiveColor!
      : look.textStyle!.color!;

  static Widget _at(double center, double extent, Widget child) =>
      PositionedDirectional(
        start: center - extent / 2,
        width: extent,
        top: 0,
        bottom: 0,
        child: Center(child: child),
      );

  Widget _row(BuildContext context, GlassMenuStyle look) {
    final entry = details.entry;
    final element = details.element;
    final String title;
    final String? subtitle;
    final Widget? icon;
    final bool destructive;
    var state = GlassMenuItemState.off;
    var submenu = false;
    Color? iconColor;
    switch (entry) {
      case GlassMenuItem():
        title = entry.title;
        subtitle = entry.subtitle;
        state = entry.state;
        icon = entry.iconVisibility == GlassMenuIconVisibility.hidden
            ? null
            : state != GlassMenuItemState.off && entry.selectedIcon != null
            ? entry.selectedIcon
            : entry.icon;
        destructive = entry.destructive;
        iconColor = entry.iconColor;
      case GlassSubmenu():
        title = entry.title;
        subtitle = entry.subtitle;
        icon = entry.icon;
        destructive = entry.destructive;
        submenu = true;
      default:
        return const SizedBox.shrink();
    }
    final color = _colorOf(look, destructive: destructive);
    final check = element.checkCenter;
    final image = element.imageCenter;
    return Stack(
      children: [
        if (check != null && state != GlassMenuItemState.off)
          _at(
            check,
            MenuLook.markSlot,
            GlassMenuCheckmark(state: state, color: color),
          ),
        if (image != null && icon != null)
          _at(
            image,
            MenuLook.imageSlot,
            IconTheme.merge(
              data: IconThemeData(
                size: MenuLook.rowIconSize,
                color: iconColor ?? color,
              ),
              child: icon,
            ),
          ),
        PositionedDirectional(
          start: element.titleStart,
          end: element.rect.width - element.titleEnd,
          top: 0,
          bottom: 0,
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .start,
            children: [
              menuText(
                context,
                title,
                MenuLook.titleRole,
                look.textStyle!,
                color,
                maxLines: element.maxLines,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: MenuLook.subtitleGap),
                menuText(
                  context,
                  subtitle,
                  MenuLook.subtitleRole,
                  GlassTheme.textStyleOf(context, MenuLook.subtitleRole),
                  look.secondaryColor!,
                  maxLines: element.maxLines,
                ),
              ],
            ],
          ),
        ),
        if (submenu)
          _at(
            details.metrics.chevronCenter,
            MenuLook.markSlot,
            Transform.flip(
              flipX: details.textDirection == TextDirection.rtl,
              child: CustomPaint(
                size: MenuLook.chevronSize,
                painter: SubmenuChevronPainter(color: color),
              ),
            ),
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, GlassMenuStyle look) {
    final entry = details.entry;
    final metrics = details.metrics;
    final String title;
    final Widget? icon;
    final bool destructive;
    var selected = false;
    var glyphless = false;
    Color? iconColor;
    switch (entry) {
      case GlassMenuItem():
        title = entry.title;
        selected = entry.state != GlassMenuItemState.off;
        glyphless = entry.iconVisibility == GlassMenuIconVisibility.hidden;
        icon = glyphless
            ? null
            : selected && entry.selectedIcon != null
            ? entry.selectedIcon
            : entry.icon;
        destructive = entry.destructive;
        iconColor = entry.iconColor;
      case GlassSubmenu():
        title = entry.title;
        icon = entry.icon;
        destructive = entry.destructive;
      default:
        return const SizedBox.shrink();
    }
    final color = _colorOf(look, destructive: destructive);
    final kind = details.element.kind;
    if (glyphless && kind == MenuPlacedKind.medium) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: menuText(
            context,
            title,
            GlassTextRole.caption1,
            GlassTheme.textStyleOf(context, GlassTextRole.caption1),
            color,
            align: TextAlign.center,
          ),
        ),
      );
    }
    if (glyphless && kind == MenuPlacedKind.small) {
      return Center(
        child: SizedBox(
          width: MenuLook.smallTitleWidth,
          child: menuText(
            context,
            title,
            MenuLook.titleRole,
            GlassTheme.textStyleOf(context, MenuLook.titleRole),
            color,
          ),
        ),
      );
    }
    if (kind == MenuPlacedKind.medium) {
      return Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: metrics.mediumLabelTop,
            child: Center(
              child: icon == null
                  ? null
                  : IconTheme.merge(
                      data: IconThemeData(
                        size: MenuLook.rowIconSize,
                        color: iconColor ?? color,
                      ),
                      child: icon,
                    ),
            ),
          ),
          Positioned(
            left: 2,
            right: 2,
            top: metrics.mediumLabelTop,
            child: menuText(
              context,
              title,
              GlassTextRole.caption1,
              GlassTheme.textStyleOf(
                context,
                GlassTextRole.caption1,
              ).merge(const TextStyle(fontWeight: FontWeight.w500)),
              color,
              maxLines: 2,
              align: TextAlign.center,
            ),
          ),
        ],
      );
    }
    final palette = kind == MenuPlacedKind.palette;
    return Stack(
      alignment: Alignment.center,
      children: [
        if (palette && selected)
          SizedBox.square(
            dimension: metrics.palettePlatter,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: look.paletteSelectionColor,
                borderRadius: .circular(metrics.palettePlatterRadius),
              ),
            ),
          ),
        if (icon != null)
          IconTheme.merge(
            data: IconThemeData(
              size: palette ? metrics.paletteImageSize : MenuLook.rowIconSize,
              color: iconColor ?? color,
            ),
            child: icon,
          ),
      ],
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        EnumProperty<MenuPlacedKind>('kind', details.element.kind),
      )
      ..add(
        FlagProperty('enabled', value: details.enabled, ifFalse: 'disabled'),
      )
      ..add(
        DiagnosticsProperty<GlassMenuStyle>('style', style, defaultValue: null),
      );
  }
}

/// A glass menu row's selection mark, the default one and a part a
/// [GlassMenuStyle.rowBuilder] may keep: a checkmark for
/// [GlassMenuItemState.on], a dash for [GlassMenuItemState.mixed], nothing
/// for [GlassMenuItemState.off].
///
/// Measured on an iPhone 16 Pro, iOS 27: the mark's bounds (menu API
/// passport, "Measured").
///
/// See also:
///
///  * [GlassMenuRow], which draws it in a row's mark column.
class const GlassMenuCheckmark({
  /// The mark's state.
  required final GlassMenuItemState state,

  /// The mark's color, resolved.
  required final Color color,
  super.key,
}) extends StatelessWidget {
  /// Creates the mark of [state].
  this;

  @override
  Widget build(BuildContext context) {
    if (state == GlassMenuItemState.off) return const SizedBox.shrink();
    final mixed = state == GlassMenuItemState.mixed;
    return CustomPaint(
      size: mixed ? MenuLook.mixedSize : MenuLook.checkSize,
      painter: MenuMarkPainter(color: color, mixed: mixed),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<GlassMenuItemState>('state', state))
      ..add(ColorProperty('color', color));
  }
}

/// A glass menu section's header, the default one and a part a
/// [GlassMenuStyle.headerBuilder] may keep: the title in the footnote style
/// and the secondary color, at the title's column.
///
/// It fills the frame it is given, which the menu gives it from
/// [GlassMenuHeaderDetails.element].
///
/// See also:
///
///  * [GlassMenuHeaderDetails], what it draws.
class const GlassMenuSectionHeader({
  /// The header it draws.
  required final GlassMenuHeaderDetails details,

  /// The header's look in place of the menu's
  /// ([GlassMenuHeaderDetails.style]), over the theme's menu style and the
  /// defaults; null draws the menu's.
  final GlassMenuStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Creates the default section header for [details].
  this;

  @override
  Widget build(BuildContext context) {
    final look = GlassMenuStyleInternal.resolve(
      context,
      style ?? details.style,
    );
    final element = details.element;
    return Stack(
      children: [
        PositionedDirectional(
          start: element.titleStart,
          end: element.rect.width - element.titleEnd,
          top: details.metrics.headerLabelTop,
          child: menuText(
            context,
            details.title,
            MenuLook.subtitleRole,
            GlassTheme.textStyleOf(context, MenuLook.subtitleRole),
            look.secondaryColor!,
          ),
        ),
      ],
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', details.title))
      ..add(
        DiagnosticsProperty<GlassMenuStyle>('style', style, defaultValue: null),
      );
  }
}

/// A glass menu card's highlight, the default one and a part a
/// [GlassMenuStyle.highlightBuilder] may keep: a pill of the highlight color
/// where [GlassMenuHighlightDetails.rrect] says, painted as it slides.
///
/// It fills the card's content.
///
/// See also:
///
///  * [GlassMenuHighlightDetails], what it paints.
class const GlassMenuHighlight({
  /// The highlight it paints.
  required final GlassMenuHighlightDetails details,

  /// The highlight's look in place of the menu's
  /// ([GlassMenuHighlightDetails.style]), over the theme's menu style and
  /// the defaults; null draws the menu's.
  final GlassMenuStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Creates the default highlight for [details].
  this;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _HighlightPainter(
      rrect: details.rrect,
      color: GlassMenuStyleInternal.resolve(
        context,
        style ?? details.style,
      ).highlightColor!,
    ),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<GlassMenuStyle>('style', style, defaultValue: null),
    );
  }
}

class _HighlightPainter({
  required final ValueListenable<RRect?> rrect,
  required final Color color,
}) extends CustomPainter {
  this : super(repaint: rrect);

  @override
  void paint(Canvas canvas, Size size) {
    final shown = rrect.value;
    if (shown == null) return;
    final paint = Paint();
    paint.color = color;
    canvas.drawRRect(shown, paint);
  }

  @override
  bool shouldRepaint(_HighlightPainter oldDelegate) =>
      !identical(oldDelegate.rrect, rrect) || oldDelegate.color != color;
}
