import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/widgets/controls/button.dart';
import 'package:apple_liquid_glass/src/widgets/controls/search_glyphs.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// What one bar's search does that the others' do not: how its measured motion
/// answers the search's events.
///
/// A [SearchHost] calls it, and the bar lays the host's parts out from that
/// motion.
@internal
abstract mixin class SearchLaw() {
  /// Whether the field rises with the keyboard: the host then rides on the
  /// keyboard ([GlassKeyboardGuide]), and holds the ride from the search's
  /// end until [returned].
  bool get followsKeyboard => true;

  /// Whether the field's losing the focus ends the search, as in a tab bar.
  /// The close button then takes no focus: Tab from the field leaves the
  /// search, and a tap on the button or Escape ends it.
  ///
  /// Elsewhere only the close button and Escape end it, and a tap elsewhere
  /// leaves the search active, as in UIKit.
  bool get blurEnds => false;

  /// Whether the motion stands where the field rests unfocused, telling its
  /// listeners when that changes; null when nothing waits for it.
  ///
  /// Meanwhile the keyboard the field rises above jumps to where it comes to
  /// rest, as the field's own motion carries the field there.
  ValueListenable<bool>? get returned => null;

  /// The field took the focus at [t], with the keyboard [keyboard] high
  /// (0 before it starts to rise).
  void begin(double t, {required double keyboard});

  /// The search ended at [t].
  void end(double t);

  /// The keyboard stands above the bottom at [t].
  void keyboardRose(double t) {}
}

/// What a [SearchHost] hands its bar to lay out.
@internal
final class const SearchParts._({
  /// The field, heard for its focus and ended by the host.
  required final Widget field,

  /// The close button, which ends the search; it takes touches and the focus
  /// only while the search is active, from the field's focus to its end.
  ///
  /// The bar moves and fades it.
  required final Widget close,

  /// How high the keyboard stands for the field's layout: where it comes
  /// to rest while it moves as the platform announces it, reached on the
  /// field's own motion ([GlassKeyboardGuide]); held from the search's end
  /// until the motion has returned, so nothing follows the keyboard down.
  required final ValueListenable<double> keyboard,

  /// Whether [keyboard] is held for a return.
  required final ValueListenable<bool> held,

  /// Ends the search as [close] does, for a bar that draws a close button
  /// of its own.
  required final VoidCallback end,
}) {}

/// The one host of a bar's search: the navigation bar's stacked search,
/// the toolbar's bottom search and the tab bar's search tab.
///
/// It hears the field's focus and starts the search on it, ends the search
/// from its close button and from Escape (the field clears its text and
/// lets the focus go), and rides on the keyboard without building. With a
/// [controller] it opens and closes the search as the controller asks, and
/// tells it when a focus opens the search and when the close button, Escape
/// or a blur that ends it closes it:
/// [builder] runs when the search starts or ends, never on a frame of the
/// motion or of the keyboard. What differs between the bars is [law] and
/// the layout [builder] makes of the [SearchParts]: where the field sits
/// at rest, what it grows out of and its measured motion.
@internal
class const SearchHost({
  /// What the bar's motion does on the search's events.
  required final SearchLaw law,

  /// The search field.
  required final Widget field,

  /// Lays the parts out.
  required final Widget Function(BuildContext context, SearchParts parts)
  builder,

  /// What assistive technology reads for the close button; the localized
  /// "Close" when null.
  final String? closeLabel,

  /// The color of the close button's cross; the label color when null.
  final Color? closeColor,

  /// The height of the field, or null for its own.
  final double? fieldHeight,

  /// The node of the group around [field] whose focus the host hears, or
  /// null for its own: a bar that gives the field the focus itself, as a
  /// tab bar's search tab does, asks it of this node's first focusable
  /// descendant, so the field keeps its own node.
  final FocusNode? fieldGroup,

  /// How present the field's glass is when the bar draws a fill under it.
  final MotionValue<double>? fieldGlass,

  /// What a touch on the field lifts, for a bar that draws the field on a
  /// capsule of its own ([GlassSearchFieldHost.press]).
  final PointerFollower? fieldPress,

  /// The search's query and open state, or null: `openView` starts the
  /// search without focusing the field, `closeView` ends it as the close
  /// button does.
  final GlassSearchController? controller,

  /// A controller whose `closeView` ends the search as the close button
  /// does, and which the search neither opens nor closes, or null: a
  /// container's, whose open state says that the field's page shows (a tab
  /// scaffold's search page beside its sidebar).
  final GlassSearchController? closedBy,
  super.key,
}) extends StatefulWidget {
  /// Hosts [field]'s search under [law].
  this;

  @override
  State<SearchHost> createState() => _SearchHostState();
}

class _SearchHostState() extends State<SearchHost> {
  late final MotionClock _clock;
  final _ends = _SearchEndSignal();
  late final _keyboard = GlassKeyboardGuide(clock: _clock);
  final _held = ValueNotifier<bool>(false);
  late final _endAction = _EndSearch(this);
  ValueListenable<bool>? _returned;
  double _inset = 0;
  bool _active = false;

  @override
  void initState() {
    super.initState();
    _clock = MotionClockScope.of(context);
    _follow();
    widget.controller?.addListener(_controlled);
    widget.closedBy?.addListener(_closed);
    if (widget.controller?.isOpen ?? false) _begin();
  }

  @override
  void didUpdateWidget(SearchHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.law.returned, widget.law.returned)) _follow();
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller?.removeListener(_controlled);
      widget.controller?.addListener(_controlled);
      _controlled();
    }
    if (!identical(oldWidget.closedBy, widget.closedBy)) {
      oldWidget.closedBy?.removeListener(_closed);
      widget.closedBy?.addListener(_closed);
      _closed();
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_controlled);
    widget.closedBy?.removeListener(_closed);
    _returned?.removeListener(_release);
    _ends.dispose();
    _keyboard.dispose();
    _held.dispose();
    super.dispose();
  }

  void _follow() {
    _returned?.removeListener(_release);
    _returned = widget.law.returned;
    _returned?.addListener(_release);
  }

  void _release() {
    if (_active || !_held.value || !(_returned?.value ?? true)) return;
    _held.value = false;
    _keyboard.held = false;
  }

  void _keyboardChanged(BuildContext context) {
    _inset = GlassKeyboard.heightOf(context);
    _keyboard.read(context, jump: _returned?.value ?? true);
    if (_inset > 0 || _keyboard.target > 0) {
      widget.law.keyboardRose(_clock.now);
    }
  }

  void _focusChanged(bool focused) {
    if (focused && !_active) {
      _begin();
    } else if (!focused && _active && widget.law.blurEnds) {
      _finish();
    }
  }

  // The controller opened or closed the search.
  void _controlled() {
    final open = widget.controller?.isOpen ?? _active;
    if (open && !_active) {
      _begin();
    } else if (!open && _active) {
      _finish();
      _ends.end();
    }
  }

  void _closed() {
    if (!(widget.closedBy?.isOpen ?? true) && _active) {
      _finish();
      _ends.end();
    }
  }

  void _begin() {
    setState(() => _active = true);
    _endAction.changed();
    _held.value = false;
    _keyboard.held = false;
    widget.law.begin(_clock.now, keyboard: _inset);
    widget.controller?.openView();
  }

  void _finish() {
    setState(() => _active = false);
    _endAction.changed();
    if (widget.law.followsKeyboard) {
      _held.value = true;
      _keyboard.held = true;
    }
    widget.law.end(_clock.now);
    _release();
    widget.controller?.closeView();
  }

  void _end() {
    if (_active && !widget.law.blurEnds) _finish();
    _ends.end();
  }

  @override
  Widget build(BuildContext context) {
    final active = _active;
    final glyph = GlassDynamicColor.resolve(
      widget.closeColor ?? GlassTheme.colorsOf(context).label,
      context,
    );
    final parts = SearchParts._(
      field: GlassSearchFieldHost(
        ends: _ends,
        height: widget.fieldHeight,
        glass: widget.fieldGlass,
        press: widget.fieldPress,
        child: Focus(
          focusNode: widget.fieldGroup,
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: _focusChanged,
          child: widget.field,
        ),
      ),
      close: IgnorePointer(
        ignoring: !active,
        // Where the field's losing the focus ends the search, the close
        // button takes none: the search would end under it and hand the
        // focus back to the field, which would start it again.
        child: ExcludeFocus(
          excluding: !active || widget.law.blurEnds,
          child: GlassButton(
            onPressed: _end,
            semanticLabel:
                widget.closeLabel ??
                GlassLocalizations.of(context).closeButtonLabel,
            child: GlassCloseIcon(color: glyph),
          ),
        ),
      ),
      keyboard: _keyboard,
      held: _held,
      end: _end,
    );
    final laidOut = Actions(
      actions: {DismissIntent: _endAction},
      child: widget.builder(context, parts),
    );
    if (!widget.law.followsKeyboard) return laidOut;
    return _KeyboardReader(onChanged: _keyboardChanged, child: laidOut);
  }
}

/// Escape ends an active search; otherwise it goes on to the route.
final class _EndSearch(final _SearchHostState _host)
    extends Action<DismissIntent> {
  void changed() => notifyActionListeners();

  @override
  bool isEnabled(DismissIntent intent) => _host._active;

  @override
  void invoke(DismissIntent intent) => _host._end();
}

/// Hears the keyboard for its host without building the host: [onChanged]
/// reads it at this widget's context whenever it changes.
class const _KeyboardReader({
  required final ValueChanged<BuildContext> onChanged,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_KeyboardReader> createState() => _KeyboardReaderState();
}

class _KeyboardReaderState() extends State<_KeyboardReader> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.onChanged(context);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// [Rect.lerp] of [a] and [b] at [t] that keeps a width or height both
/// share exactly: the origin moves as [Rect.lerp] moves it, but a side
/// that does not change keeps its length to the bit, so what the box holds
/// is not laid out again for rounding.
@internal
Rect lerpRect(Rect a, Rect b, double t) {
  final at = Rect.lerp(a, b, t)!;
  return Rect.fromLTWH(
    at.left,
    at.top,
    a.width == b.width ? a.width : at.width,
    a.height == b.height ? a.height : at.height,
  );
}

/// The signal a search's close button fires through [end] when the search
/// ends.
class _SearchEndSignal() extends ChangeNotifier {
  void end() => notifyListeners();
}
