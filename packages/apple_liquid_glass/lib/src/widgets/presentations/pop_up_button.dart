import 'package:apple_liquid_glass/src/foundation/ambient.dart';
import 'package:apple_liquid_glass/src/widgets/controls/button.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_style.dart';
import 'package:flutter/widgets.dart';

/// Builds the button of a [GlassPopUpButton] from [details]: its label and
/// what opens the menu.
typedef GlassPopUpButtonBuilder = Widget Function(
  BuildContext context,
  GlassPopUpButtonDetails details,
);

/// What a [GlassPopUpButtonBuilder] builds the button from.
///
/// See also:
///
///  * [GlassPopUpButtonBuilder], which gets them.
///  * [GlassPopUpButton], which fills them in.
@immutable
final class const GlassPopUpButtonDetails({
  /// Opens the menu, or null while the button is disabled.
  required final VoidCallback? onPressed,

  /// The chosen value's title with the pop-up chevrons.
  required final Widget label,

  /// The pop-up's [GlassPopUpButton.statesController], for the button to
  /// take.
  final WidgetStatesController? statesController,

  /// The pop-up's [GlassPopUpButton.focusNode], for the button to take.
  final FocusNode? focusNode,
}) {
  /// Describes a button showing [label] that [onPressed] opens.
  this;
}

/// A button that shows its chosen value and opens a menu of the others.
///
/// UIKit: `UIButton` with a `menu`, `showsMenuAsPrimaryAction` and
/// `changesSelectionAsPrimaryAction`. SwiftUI: `Picker` in the `.menu`
/// style. Flutter: `DropdownButton`.
///
/// ```dart
/// GlassPopUpButton<String>(
///   value: sort,
///   menuChildren: const [
///     GlassPopUpItem(value: 'name', title: 'Name'),
///     GlassPopUpItem(value: 'date', title: 'Date'),
///     GlassSubmenu(
///       title: 'More',
///       children: [GlassPopUpItem(value: 'size', title: 'Size')],
///     ),
///   ],
///   onChanged: (value) => setState(() => sort = value),
///   builder: (context, details) => GlassButton.gray(
///     onPressed: details.onPressed,
///     statesController: details.statesController,
///     focusNode: details.focusNode,
///     child: details.label,
///   ),
/// )
/// ```
///
/// The menu is any menu of [menuChildren]: its [GlassPopUpItem]s stand for
/// values of [T], at the top or in sections, submenus and deferred groups,
/// beside any other entry. The button shows the title of the first option
/// holding [value] and, 4 points after it, UIKit's up and down chevrons,
/// 12.33 by 14.67: two strokes 8.67 wide, 5 tall, in the label's color. An
/// option inside a [GlassMenuDeferred] gives its title once the menu has
/// loaded it; until then the label is empty. The button keeps that answer
/// under the group's [GlassMenuDeferred.cacheKey], as the menu's cache does,
/// so a group whose `load` is a closure made in every build needs an `id`
/// for the label to outlast the next build. A tap opens a [GlassMenuAnchor]
/// menu with the option of [value] checked, and an option chosen calls
/// [onChanged]. [builder] gives the button, a glass [GlassButton] by
/// default; the sample above builds UIKit's gray one. A null [onChanged]
/// disables it.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the chevrons' box, ink and
/// place, on gray and glass pop-up buttons (button passport, "Pop-up
/// chevrons").
///
/// See also:
///
///  * [GlassMenuAnchor], which opens its menu.
///  * [GlassMenuSelection], what the anchor is given to check and report
///    the options.
///  * `GlassPicker`, wheels that pick a value in place.
///  * `DropdownButton`, Flutter's button with a menu of values.
class const GlassPopUpButton<T>({
  /// The chosen value; the option that holds it shows on the button.
  required final T value,

  /// The menu's entries, among them [GlassPopUpItem]s of [T].
  required final List<GlassMenuEntry> menuChildren,

  /// Called with the value of an option chosen from the menu; null disables
  /// the button.
  required final ValueChanged<T>? onChanged,

  /// Builds the button around its label, or null for a [GlassButton].
  final GlassPopUpButtonBuilder? builder,

  /// The look of the menu this button opens, over the theme's [GlassMenuStyle].
  final GlassMenuStyle? style,

  /// The order of the menu's entries when opening upward or downward.
  final GlassMenuOrder order = GlassMenuOrder.automatic,

  /// Opens and closes the button's menu from code, or null.
  final GlassMenuController? controller,

  /// Called when the menu starts to show.
  final VoidCallback? onOpen,

  /// Called when the menu has gone.
  final VoidCallback? onClose,

  /// What the menu is called for screen readers, or null for the button's
  /// label.
  final String? semanticLabel,

  /// The states of the button, which [builder] is given to hand to its
  /// control; the default [GlassButton] takes it. The app's to dispose.
  final WidgetStatesController? statesController,

  /// The focus node of the button, which [builder] is given to hand to its
  /// control; the default [GlassButton] takes it. The app's to dispose.
  final FocusNode? focusNode,
  super.key,
}) extends StatefulWidget {
  /// Creates a pop-up button showing the option of [value].
  this;

  @override
  State<GlassPopUpButton<T>> createState() => _GlassPopUpButtonState<T>();
}

class _GlassPopUpButtonState<T>() extends State<GlassPopUpButton<T>> {
  // What the menu's deferred groups answered, by their cache keys.
  final _loaded = <Object, List<GlassMenuEntry>>{};

  // The menu's entries, each deferred group wrapped to keep its answer.
  late List<GlassMenuEntry> _entries = _kept(widget.menuChildren);

  @override
  void didUpdateWidget(GlassPopUpButton<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.menuChildren, widget.menuChildren)) {
      _entries = _kept(widget.menuChildren);
    }
  }

  static bool _defers(GlassMenuEntry entry) => switch (entry) {
    GlassMenuDeferred() => true,
    GlassMenuSection(:final children) ||
    GlassSubmenu(:final children) => children.any(_defers),
    _ => false,
  };

  List<GlassMenuEntry> _kept(List<GlassMenuEntry> entries) {
    if (!entries.any(_defers)) return entries;
    return [
      for (final entry in entries)
        switch (entry) {
          GlassMenuDeferred() => GlassMenuDeferred(
            () => _load(entry),
            cache: entry.cache,
            id: entry.cacheKey,
            loadingTitle: entry.loadingTitle,
          ),
          GlassMenuSection(:final children) when children.any(_defers) =>
            GlassMenuSection(
              title: entry.title,
              singleSelection: entry.singleSelection,
              elementSize: entry.elementSize,
              palette: entry.palette,
              maxTitleLines: entry.maxTitleLines,
              children: _kept(children),
            ),
          GlassSubmenu(:final children) when children.any(_defers) =>
            GlassSubmenu(
              title: entry.title,
              subtitle: entry.subtitle,
              icon: entry.icon,
              destructive: entry.destructive,
              enabled: entry.enabled,
              hidden: entry.hidden,
              children: _kept(children),
            ),
          _ => entry,
        },
    ];
  }

  Future<List<GlassMenuEntry>> _load(GlassMenuDeferred deferred) async {
    final answer = await deferred.load();
    if (mounted) setState(() => _loaded[deferred.cacheKey] = answer);
    return _kept(answer);
  }

  String? _titleIn(List<GlassMenuEntry> entries) {
    for (final entry in entries) {
      final title = switch (entry) {
        GlassPopUpItem<Object?>(:final value, :final title)
            when value == widget.value =>
          title,
        GlassMenuSection(:final children) ||
        GlassSubmenu(:final children) => _titleIn(children),
        GlassMenuDeferred(:final cacheKey) => switch (_loaded[cacheKey]) {
          final answer? => _titleIn(answer),
          null => null,
        },
        _ => null,
      };
      if (title != null) return title;
    }
    return null;
  }

  void _report(Object? value) => widget.onChanged?.call(value as T);

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(_titleIn(_entries) ?? '', maxLines: 1)),
        const SizedBox(width: _PopUpChevrons.gap),
        const _PopUpChevrons(),
      ],
    );
    final build =
        widget.builder ??
        (context, details) => GlassButton(
          onPressed: details.onPressed,
          statesController: details.statesController,
          focusNode: details.focusNode,
          child: details.label,
        );
    return GlassMenuAnchor(
      controller: widget.controller,
      style: widget.style,
      order: widget.order,
      semanticLabel: widget.semanticLabel,
      onOpen: widget.onOpen,
      onClose: widget.onClose,
      enabled: enabled,
      selection: GlassMenuSelection(
        value: widget.value,
        onChanged: enabled ? _report : null,
      ),
      menuChildren: _entries,
      builder: (context, controller, _) => build(
        context,
        GlassPopUpButtonDetails(
          onPressed: enabled ? controller.open : null,
          label: label,
          statesController: widget.statesController,
          focusNode: widget.focusNode,
        ),
      ),
    );
  }
}

/// UIKit's `chevron.up.chevron.down` of a pop-up button: two chevrons 8.67
/// wide and 5 tall in a 12.33 by 14.67 box, 1.67 in from its leading side,
/// the upper from 1 point down, the lower from 8.67 (screenshot of the iOS
/// 27.2 simulator at 3x).
class const _PopUpChevrons() extends StatelessWidget {
  static const double gap = 4;
  static const Size size = Size(12.33, 14.67);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: size,
      painter: _ChevronsPainter(glyphColorOf(context)),
    ),
  );
}

class _ChevronsPainter(final Color color) extends CustomPainter {
  static const double _stroke = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    const half = _stroke / 2;
    const left = 1.67 + half;
    const right = 1.67 + 8.67 - half;
    const middle = 1.67 + 8.67 / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(
        Path()
          ..moveTo(left, 6 - half)
          ..lineTo(middle, 1 + half)
          ..lineTo(right, 6 - half),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(left, 8.67 + half)
          ..lineTo(middle, 13.67 - half)
          ..lineTo(right, 8.67 + half),
        paint,
      );
  }

  @override
  bool shouldRepaint(_ChevronsPainter oldDelegate) =>
      oldDelegate.color != color;
}
