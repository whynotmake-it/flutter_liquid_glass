import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/src/foundation/ambient.dart';
import 'package:apple_liquid_glass/src/foundation/tint_adjustment.dart';
import 'package:apple_liquid_glass/src/surfaces/material_context.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassInterfaceLevel, GlassStackHost;

/// Where a presentation's own place begins: what it carries from where it
/// was shown, and what it starts afresh.
///
/// Every presentation of the package wraps what it shows in one, sheets,
/// popovers, alerts, full screens, the date picker, menus and tooltips; a
/// presentation of the app's own on `showPresentation` or
/// `PresentationPortal` wraps its content in one to follow the same rule.
///
/// Carried: the configuration, which is how things look and move, not where
/// they are. A route carries what an `InheritedTheme` captures from where it
/// was shown: the theme, the traits a `GlassTraitsOverride` sets, the motion
/// preferences and the renderer. A portal's content is built under the
/// control it opened from and inherits all of it.
///
/// Started afresh: what the place says about its content. The content sits
/// on an opaque fill ([GlassMaterialContext.opaque]) and its glass reads the
/// screen ([GlassMaterialScope.opaque] with no color), whatever lay around the
/// control it opened from; its default text is the body role in the label
/// color, with nothing of the text style around it, and its icons take the
/// label color. The interface level is [level]. The content stands one
/// presentation deeper than where it was shown: a presentation shown from
/// it dims its tint, one shown from under it does not, and a
/// [GlassTintAdjustment] around the control it opened from does not reach it.
///
/// Not reset: the window: a route lays out in the navigator's, and a portal
/// reads its geometry from the overlay.
///
/// See also:
///
///  * [GlassInterfaceLevel], the level it writes.
///  * [GlassMaterialScope], which a presentation that draws glass behind its
///    content puts inside it.
class const GlassPresentationBoundary({
  /// The interface level of the content: [GlassInterfaceLevel.elevated] for
  /// a presentation that rises over the content below, as a sheet,
  /// popover, alert or the date picker does; [GlassInterfaceLevel.base] for
  /// one that replaces it, as a full screen does; null to keep the level of
  /// where it was shown, as a menu or tooltip does.
  required final GlassInterfaceLevel? level,

  /// The presentation.
  required final Widget child,

  /// The stack a presentation shown from inside stands on, as a sheet
  /// gives its own; null for none, except that a boundary that keeps the
  /// level of where it was shown ([level] null, a menu's or a tooltip's)
  /// keeps the stack it stands on too.
  final GlassStackHost? stackHost,
  super.key,
}) extends StatelessWidget {
  /// Starts the place of the presentation [child].
  this;

  /// The stack a presentation shown from [context] stands on: the
  /// [stackHost] of the nearest boundary that places one, or null.
  ///
  /// Read it as the presentation is created; it makes no dependency. A
  /// presentation of the app's own stacks its [GlassStackedPresence] on it
  /// as it comes in and unstacks it as it goes, as a glass sheet does.
  static GlassStackHost? maybeStackHostOf(BuildContext context) =>
      GlassTintAdjustmentInternal.maybeStackHostOf(context);

  @override
  Widget build(BuildContext context) {
    final placed = GlassTintAdjustmentInternal.presented(
      context,
      stackHost: stackHost,
      keepsStack: this.level == null,
      child: GlassMaterialScope.opaque(
        child: DefaultTextStyle(
          style: const TextStyle(),
          child: GlassPlaceStyle(child: child),
        ),
      ),
    );
    final level = this.level;
    if (level == null) return placed;
    return GlassTraitsOverride(
      data: GlassTraitsOverrideData(interfaceLevel: level),
      child: placed,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<GlassInterfaceLevel>('level', level))
      ..add(DiagnosticsProperty<GlassStackHost>('stackHost', stackHost));
  }
}
