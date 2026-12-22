import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu.dart';
import 'package:apple_liquid_glass/src/raw/caret_drag.dart';
import 'package:apple_liquid_glass/src/raw/selection_handles.dart';
import 'package:apple_liquid_glass/src/raw/text_loupe.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The editable text a field's details give its builder, in the look the
/// builder hands it: one shape for every field's `text()`.
typedef GlassEditableTextOf = Widget Function({
  required TextStyle style,
  required Color cursorColor,
  required GlassTextScale scale,
  Color? selectionColor,
  Color? handleColor,
  Color? backgroundCursorColor,
  GlassTextLoupeBuilder? loupeBuilder,
});

/// The editable text of a field, shared by its states: the controller and
/// focus node the widget gives or the state's own, the text's selection
/// gestures, the [EditableText] with its semantics and system edit menu,
/// and the loupe its long press and handle drags raise.
mixin GlassEditable<T extends StatefulWidget> on State<T>, RestorationMixin<T>
    implements TextSelectionGestureDetectorBuilderDelegate {
  /// The text the widget gives, or null for the state's own.
  TextEditingController? get givenController;

  /// The focus node the widget gives, or null for the state's own.
  FocusNode? get givenFocusNode;

  /// Whether the field takes input.
  bool get editable;

  /// Called when the field gains or loses the focus.
  void focusChanged();

  /// Called for a tap on the field: the first of a series on the text, and
  /// each tap around it that no button in the field takes; or null.
  VoidCallback? get onTap;

  final _editableKey = GlobalKey<EditableTextState>();
  late final TextSelectionGestureDetectorBuilder _gestures = _EditableGestures(
    this,
  );
  RestorableTextEditingController? _ownController;
  FocusNode? _ownFocus;
  FocusNode? _listened;
  bool _handles = false;

  late final TextLoupeMotion _loupe = TextLoupeMotion(
    clock: MotionClockScope.of(context),
  );
  late final MotionSelection<GlassFrame> _loupeFrame = _loupe.select(
    (m) => GlassFrame(
      shape: LiquidRoundedSuperellipse(radius: m.radiusAt(m.now)),
      rect: m.bodyAt(m.now),
      scaleX: m.scaleXAt(m.now),
      scaleY: m.scaleYAt(m.now),
      lift: 1,
      opacity: m.opacityAt(m.now),
    ),
  );
  late final MotionSelection<Matrix4> _loupeLens = _loupe.select((m) {
    final shown = m.zoomCenterShownAt(m.now) + _loupeOrigin;
    final focus = m.zoomCenter + _loupeOrigin;
    final zoom = m.zoomAt(m.now);
    return Matrix4.translationValues(
      shown.dx - zoom * focus.dx,
      shown.dy - zoom * focus.dy,
      0,
    )..scaleByDouble(zoom, zoom, 1, 1);
  });
  late final MotionSelection<bool> _loupeShown = _loupe.select(
    (m) => m.isShownAt(m.now),
  );
  late final _loupeMagnifier = TextMagnifierConfiguration(
    magnifierBuilder: _raiseLoupe,
  );
  final _loupePortal = OverlayPortalController();
  final _text = GlobalKey();
  GlassTextLoupeBuilder? _loupeBuilder;
  ValueNotifier<MagnifierInfo>? _loupeInfo;
  CaretDrag? _loupeDrag;
  CaretDrag? _caretDrag;
  Offset _caretDragOrigin = Offset.zero;
  bool _caretHidden = false;
  bool _pressesCaret = false;
  Offset _loupeOrigin = Offset.zero;
  int _loupeSession = 0;
  bool _hearsLoupe = false;

  /// Hears the taps on the field around its text for [onTap], which the
  /// text's own gestures report on the text: an interaction of the field's
  /// input region that never holds a touch and joins none on the text.
  @protected
  late final Interaction tapReport = _TapReport(this);

  /// The press on the text that grabs or places the caret and raises the
  /// loupe on iOS, as UIKit's does (`_CaretPress`): an interaction of the
  /// field's input region, beside [tapReport].
  @protected
  late final Interaction caretPress = _CaretPress(this);

  bool _onText(Offset global) {
    final box = _editableKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    return (Offset.zero & box.size).contains(box.globalToLocal(global));
  }

  RenderEditable? get _renderEditable {
    final render = _editableKey.currentState?.renderEditable;
    return render != null && render.attached && render.hasSize ? render : null;
  }

  // The caret of a collapsed selection in the text's own coordinates, where
  // [_CaretPress] measures, or null.
  Rect? _caret(RenderEditable render) {
    final selection = controller.selection;
    if (!focusNode.hasFocus || !selection.isValid || !selection.isCollapsed) {
      return null;
    }
    return render.getLocalRectForCaret(selection.extent);
  }

  bool _onSelection(Offset global) {
    final render = _renderEditable;
    final selection = controller.selection;
    if (render == null || !selection.isValid || selection.isCollapsed) {
      return false;
    }
    final local = render.globalToLocal(global);
    return render
        .getBoxesForSelection(selection)
        .any((box) => box.toRect().contains(local));
  }

  void _pressBegan(Offset start, {required bool long}) {
    final state = _editableKey.currentState;
    final render = _renderEditable;
    if (state == null || render == null) return;
    final local = render.globalToLocal(start);
    final caret = _caret(render);
    final grab =
        caret != null &&
        _CaretPress.distanceTo(caret, local) < _CaretPress.near;
    if (!focusNode.hasFocus) {
      state.requestKeyboard();
      render.hasFocus = true;
    }
    state.hideToolbar();
    _caretDragOrigin = local;
    _caretDrag = CaretDrag(
      start: local,
      offset: grab ? local - caret.center : Offset.zero,
      startFromTop: grab ? local.dy - caret.top : 0,
    );
    if (!grab || long) MotionHaptic.selection.play(context);
    render.selectPositionAt(
      from: start,
      cause: SelectionChangedCause.longPress,
    );
    final selection = state.textEditingValue.selection;
    state.updateFloatingCursor(
      RawFloatingCursorPoint(
        state: FloatingCursorDragState.Start,
        startLocation: (
          local,
          TextPosition(
            offset: selection.baseOffset,
            affinity: selection.affinity,
          ),
        ),
        offset: Offset.zero,
      ),
    );
    setState(() => _caretHidden = true);
    state.showMagnifier(start);
  }

  // Moves the caret and its floating cursor where the rule puts the finger at
  // [finger], and gives that point in global coordinates; null once the press
  // has ended.
  Offset? _alignCaret(Offset finger) {
    final state = _editableKey.currentState;
    final render = _renderEditable;
    final drag = _caretDrag;
    if (state == null || render == null || drag == null) return null;
    final aligned = drag.align(
      render.globalToLocal(finger),
      bottom: render.size.height,
    );
    final point = render.localToGlobal(aligned);
    render.selectPositionAt(
      from: point,
      cause: SelectionChangedCause.longPress,
    );
    state.updateFloatingCursor(
      RawFloatingCursorPoint(
        state: FloatingCursorDragState.Update,
        offset: aligned - _caretDragOrigin,
      ),
    );
    return point;
  }

  void _pressMoved(Offset finger) {
    final point = _alignCaret(finger);
    final state = _editableKey.currentState;
    if (point == null || state == null) return;
    if (_caretDrag?.dropped ?? true) {
      state.hideMagnifier();
    } else {
      state.showMagnifier(point);
    }
  }

  void _pressEnded(Offset finger) {
    _alignCaret(finger);
    _endPress();
  }

  void _endPress() {
    _caretDrag = null;
    final state = _editableKey.currentState;
    if (state == null) return;
    state.hideMagnifier();
    if (state.textEditingValue.selection.isCollapsed) {
      state.updateFloatingCursor(
        RawFloatingCursorPoint(state: FloatingCursorDragState.End),
      );
    } else {
      _showCaret();
    }
  }

  void _onHandleTapped() {
    if (controller.selection.isCollapsed) {
      _editableKey.currentState?.toggleToolbar();
    }
  }

  void _showCaret() {
    if (mounted && _caretHidden) setState(() => _caretHidden = false);
  }

  void _pressSettled({required bool menu}) {
    if (_caretDrag != null) return;
    _showCaret();
    if (menu && controller.selection.isValid) {
      _editableKey.currentState?.showToolbar();
    }
  }

  /// The field's text: the widget's controller, or the state's own, which
  /// restores its text and selection under a `restorationId`, as a
  /// `TextField`'s does.
  TextEditingController get controller =>
      givenController ?? _ownController!.value;

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    if (givenController != null) return;
    registerForRestoration(
      _ownController ??= RestorableTextEditingController(),
      'text',
    );
  }

  /// The field's focus node.
  FocusNode get focusNode =>
      givenFocusNode ?? (_ownFocus ??= FocusNode(debugLabel: '$T'));

  @override
  GlobalKey<EditableTextState> get editableTextKey => _editableKey;

  @override
  bool get forcePressEnabled => false;

  @override
  bool get selectionEnabled => editable;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(T oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (givenController == null && _ownController == null) {
      registerForRestoration(
        _ownController = RestorableTextEditingController(),
        'text',
      );
    }
    _listen();
    if (!editable && focusNode.hasFocus) focusNode.unfocus();
  }

  // As a text field shows them: after a touch that would show the menu,
  // on text or after a long press, never from the keys or a pointer.
  bool _showsHandles(SelectionChangedCause? cause, {required bool readOnly}) {
    if (!_gestures.shouldShowSelectionToolbar ||
        !_gestures.shouldShowSelectionHandles) {
      return false;
    }
    if (!editable || cause == SelectionChangedCause.keyboard) return false;
    if (readOnly && controller.selection.isCollapsed) return false;
    if (cause == SelectionChangedCause.longPress ||
        cause == SelectionChangedCause.stylusHandwriting) {
      return true;
    }
    return controller.text.isNotEmpty;
  }

  void _listen() {
    final focus = focusNode;
    if (identical(focus, _listened)) return;
    _listened?.removeListener(focusChanged);
    _listened = focus..addListener(focusChanged);
  }

  // Flutter shows its magnifier from the text's long press and handle drags
  // and moves it through [info]; the relay it puts in its place leaves when
  // the gesture ends.
  Widget? _raiseLoupe(
    BuildContext context,
    MagnifierController controller,
    ValueNotifier<MagnifierInfo> info,
  ) {
    if (_loupeBuilder == null) return null;
    final place = _loupePlace(info.value);
    if (place == null) return null;
    _loupeInfo?.removeListener(_moveLoupe);
    _loupeInfo = info..addListener(_moveLoupe);
    if (!_hearsLoupe) {
      _hearsLoupe = true;
      _loupeShown.addListener(_loupeShownChanged);
    }
    _loupeOrigin = place.origin;
    _loupeDrag = _caretDrag == null ? CaretDrag(start: place.point) : null;
    _loupe.open(
      _loupe.clock.now,
      caret: place.caret,
      point: place.point,
      bounds: place.bounds,
    );
    if (!_loupePortal.isShowing) _loupePortal.show();
    final session = ++_loupeSession;
    return LoupeRelay(() => _closeLoupe(session));
  }

  void _moveLoupe() {
    final info = _loupeInfo;
    final place = info == null ? null : _loupePlace(info.value);
    if (place == null) return;
    if (place.origin != _loupeOrigin) {
      setState(() => _loupeOrigin = place.origin);
    }
    if (_loupeDrag case final drag?) {
      drag.align(place.point);
      if (drag.dropped) {
        _loupe.close(_loupe.clock.now);
        return;
      }
    }
    _loupe.move(_loupe.clock.now, caret: place.caret, point: place.point);
  }

  void _closeLoupe(int session) {
    if (session != _loupeSession) return;
    _loupeInfo?.removeListener(_moveLoupe);
    _loupeInfo = null;
    _loupeDrag = null;
    if (mounted) _loupe.close(_loupe.clock.now);
  }

  void _loupeShownChanged() {
    if (!_loupe.isShownAt(_loupe.now) && _loupePortal.isShowing) {
      _loupePortal.hide();
    }
  }

  // The loupe stands on the root overlay, where Flutter places its
  // magnifier and in whose coordinates it reports the caret: above every
  // nested navigator, and clear of any layer of an offset that would move
  // a backdrop's magnification off the view's coordinates.
  ({Rect caret, Offset point, Rect bounds, Offset origin})? _loupePlace(
    MagnifierInfo info,
  ) {
    final root = context
        .findRootAncestorStateOfType<OverlayState>()
        ?.context
        .findRenderObject();
    if (root is! RenderBox || !root.hasSize) return null;
    return (
      caret: info.caretRect,
      point: info.globalGesturePosition,
      bounds: Offset.zero & root.size,
      origin: root.localToGlobal(Offset.zero),
    );
  }

  Widget _loupeOverlay(BuildContext context) {
    final builder = _loupeBuilder;
    if (builder == null) return const SizedBox.shrink();
    final loupe = builder(
      context,
      GlassTextLoupeDetailsInternal.create(
        frame: _loupeFrame,
        lens: _loupeLens,
        origin: _loupeOrigin,
      ),
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        // A layer of its own keeps the app's ground under the overlay as it
        // was painted, but one off the view's corner would move a backdrop's
        // magnification ([_loupePlace]).
        child: _loupeOrigin == Offset.zero
            ? RepaintBoundary(child: loupe)
            : loupe,
      ),
    );
  }

  @override
  void dispose() {
    _loupeInfo?.removeListener(_moveLoupe);
    if (_hearsLoupe) _loupeShown.removeListener(_loupeShownChanged);
    _listened?.removeListener(focusChanged);
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  /// The editable text in [style], with its selection gestures while the field
  /// takes input, read by accessibility as [semanticLabel] with [semanticHint];
  /// its edit menu is [contextMenuBuilder]'s, or the platform's own where
  /// one can show when that is null (`PlatformEditMenu`).
  ///
  /// The cursor is [cursorColor], and its resting ghost while a force press
  /// moves it [backgroundCursorColor], or else the cursor's color. The
  /// selection is drawn in [selectionColor] and a touch's handles in
  /// [handleColor], each by default as UIKit draws them for [cursorColor]
  /// ([GlassColors.selectionFor], [GlassColors.selectionHandleFor]);
  /// [selectionControls] replaces the handles, which by default a touch
  /// platform shows and others do not; give controls that compare equal at
  /// every build, as Flutter's own are, since new ones rebuild the selection
  /// overlay and close the loupe with it.
  ///
  /// The keyboard takes [keyboardAppearance], or else the traits'
  /// brightness; [maxLength] adds a formatter that keeps that many
  /// characters.
  ///
  /// On iOS a press on the text of a field that takes input grabs the caret
  /// or places it under the finger and moves it as UIKit's does
  /// ([caretPress]); it and a handle drag raise the loupe [loupeBuilder]
  /// builds, or none when it is null. Elsewhere, and on read-only text,
  /// Flutter's long press does.
  Widget editableText({
    required TextStyle style,
    required GlassTextScale textScale,
    required Color cursorColor,
    required String? semanticLabel,
    Color? backgroundCursorColor,
    String? semanticHint,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool autocorrect = true,
    bool enableSuggestions = true,
    bool obscureText = false,
    int? maxLines = 1,
    int? minLines,
    int? maxLength,
    bool autofocus = false,
    Iterable<String>? autofillHints,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    VoidCallback? onEditingComplete,
    ValueChanged<String>? onSubmitted,
    TapRegionCallback? onTapOutside,
    bool readOnly = false,
    TextAlign textAlign = TextAlign.start,
    ScrollPhysics? scrollPhysics,
    ScrollController? scrollController,
    bool expands = false,
    Brightness? keyboardAppearance,
    SmartDashesType? smartDashesType,
    SmartQuotesType? smartQuotesType,
    SpellCheckConfiguration? spellCheckConfiguration,
    UndoHistoryController? undoController,
    TextSelectionControls? selectionControls,
    double cursorWidth = 2,
    Radius? cursorRadius,
    Color? selectionColor,
    Color? handleColor,
    EditableTextContextMenuBuilder? contextMenuBuilder,
    GlassTextLoupeBuilder? loupeBuilder,
  }) {
    _loupeBuilder = loupeBuilder;
    _pressesCaret =
        editable && !readOnly && defaultTargetPlatform == TargetPlatform.iOS;
    final touch = switch (defaultTargetPlatform) {
      TargetPlatform.iOS ||
      TargetPlatform.android ||
      TargetPlatform.fuchsia => true,
      TargetPlatform.macOS ||
      TargetPlatform.linux ||
      TargetPlatform.windows => false,
    };
    // The handles and the menu stand in an overlay: a field without one
    // shows neither.
    final overlay = Overlay.maybeOf(context) != null;
    final text = EditableText(
      key: _editableKey,
      controller: controller,
      focusNode: focusNode,
      readOnly: readOnly || !editable,
      textAlign: textAlign,
      scrollPhysics: scrollPhysics,
      scrollController: scrollController,
      expands: expands,
      autofocus: autofocus,
      style: style,
      textScaler: textScale.scaler,
      cursorColor: cursorColor,
      backgroundCursorColor: _caretHidden
          ? const Color(0x00000000)
          : backgroundCursorColor ?? cursorColor,
      cursorWidth: cursorWidth,
      cursorRadius: cursorRadius,
      selectionColor:
          selectionColor ?? GlassColors.selectionFor(cursorColor, context),
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      keyboardAppearance:
          keyboardAppearance ?? GlassTraits.of(context).brightness,
      textCapitalization: textCapitalization,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      smartDashesType: smartDashesType,
      smartQuotesType: smartQuotesType,
      spellCheckConfiguration: spellCheckConfiguration,
      undoController: undoController,
      obscureText: obscureText,
      maxLines: maxLines,
      minLines: minLines,
      autofillHints: autofillHints,
      inputFormatters: [
        ...?inputFormatters,
        if (maxLength case final most?) LengthLimitingTextInputFormatter(most),
      ],
      rendererIgnoresPointer: true,
      contextMenuBuilder: !overlay
          ? null
          : contextMenuBuilder ??
                (PlatformEditMenu.isSupported(context)
                    ? (context, state) => PlatformEditMenu.editableText(
                        editableTextState: state,
                      )
                    : null),
      onChanged: onChanged,
      onEditingComplete: onEditingComplete,
      onSubmitted: onSubmitted,
      onTapOutside: onTapOutside,
      selectionControls: !editable || !overlay
          ? null
          : selectionControls ??
                (touch
                    ? LollipopControls(
                        handleColor ??
                            GlassColors.selectionHandleFor(cursorColor),
                      )
                    : null),
      showSelectionHandles: _handles,
      onSelectionChanged: (selection, cause) {
        if (cause == SelectionChangedCause.forcePress && _caretDrag == null) {
          _showCaret();
        }
        final shows = _showsHandles(cause, readOnly: readOnly);
        if (shows != _handles) setState(() => _handles = shows);
      },
      onSelectionHandleTapped: _onHandleTapped,
      magnifierConfiguration: loupeBuilder == null
          ? TextMagnifierConfiguration.disabled
          : _loupeMagnifier,
    );
    return MotionScope(
      key: _text,
      motion: _loupe,
      child: OverlayPortal(
        controller: _loupePortal,
        overlayLocation: OverlayChildLocation.rootOverlay,
        overlayChildBuilder: _loupeOverlay,
        child: Semantics(
          label: semanticLabel,
          hint: semanticHint,
          child: editable
              ? _gestures.buildGestureDetector(
                  behavior: HitTestBehavior.translucent,
                  child: text,
                )
              : IgnorePointer(child: ExcludeFocus(child: text)),
        ),
      ),
    );
  }
}

/// The text's selection gestures, which tell the field's `onTap` of the
/// first tap of a series on the text, as a `TextField`'s do.
final class _EditableGestures(final GlassEditable<StatefulWidget> _owner)
    extends TextSelectionGestureDetectorBuilder {
  this : super(delegate: _owner);

  @override
  void onUserTap() => _owner.onTap?.call();

  // Where the field's caret press takes the text's long press, the text
  // hears no long press of Flutter's.
  @override
  Widget buildGestureDetector({
    required Widget child,
    Key? key,
    HitTestBehavior? behavior,
  }) {
    if (!_owner._pressesCaret) {
      return super.buildGestureDetector(
        key: key,
        behavior: behavior,
        child: child,
      );
    }
    return TextSelectionGestureDetector(
      key: key,
      onTapTrackStart: onTapTrackStart,
      onTapTrackReset: onTapTrackReset,
      onTapDown: onTapDown,
      onForcePressStart: delegate.forcePressEnabled ? onForcePressStart : null,
      onForcePressEnd: delegate.forcePressEnabled ? onForcePressEnd : null,
      onSecondaryTap: onSecondaryTap,
      onSecondaryTapDown: onSecondaryTapDown,
      onSingleTapUp: onSingleTapUp,
      onSingleTapCancel: onSingleTapCancel,
      onUserTap: onUserTap,
      onDoubleTapDown: onDoubleTapDown,
      onTripleTapDown: onTripleTapDown,
      onDragSelectionStart: onDragSelectionStart,
      onDragSelectionUpdate: onDragSelectionUpdate,
      onDragSelectionEnd: onDragSelectionEnd,
      onUserTapAlwaysCalled: onUserTapAlwaysCalled,
      behavior: behavior,
      child: child,
    );
  }

  @override
  void onSingleLongTapStart(LongPressStartDetails details) {
    if (delegate.selectionEnabled &&
        !renderEditable.hasFocus &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      // UIKit focuses a field a long press finds unfocused and goes on as on
      // a focused one, the caret under the finger rather than Flutter's
      // selected word (text field passport). The text learns of the focus
      // only in its next build.
      editableText.requestKeyboard();
      renderEditable.hasFocus = true;
    }
    super.onSingleLongTapStart(details);
  }
}

/// A tap on the field around its text, which the text's gestures do not
/// see, for the field's `onTap`: it never holds the touch, so a button in
/// the field, such as its clear button, takes the press instead.
final class _TapReport(final GlassEditable<StatefulWidget> _owner)
    extends Interaction {
  this : super(role: InteractionRole.content);

  late final _tap = TapInteraction(onTap: (t) => _owner.onTap?.call());

  @override
  bool accepts(PointerDownInput down) =>
      super.accepts(down) &&
      _owner.onTap != null &&
      !_owner._onText(down.globalPosition);

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when !accepts(input):
        break;
      default:
        _tap.handle(input);
    }
    return InteractionUpdate.none;
  }
}

/// iOS's press on the text of a field that takes input: it grabs the caret
/// or places it under the finger, moves it by UIKit's line rule
/// ([CaretDrag]) under a floating cursor, and raises the loupe.
///
/// Its delay is chosen at touch-down: [nearDelay] on a focused field for a
/// finger within [near] of the caret's center that is not the second tap of
/// a double tap, [delay] otherwise. A finger that travels more than 8 points
/// first fails it, and so does a release. Recognized, it holds the touch:
/// within [near] of the caret's rect on a focused field it grabs the caret,
/// which keeps the finger's offset from then on, so a still press by the
/// caret, a slow tap among them, leaves it where it was; farther, the caret
/// follows the finger itself. Either way the caret first hops under the
/// touch. A press away from the caret or recognized after [delay] plays a
/// selection haptic. The real caret hides while the floating cursor moves,
/// and comes back once the floating cursor has glided onto it after the
/// release; the edit menu shows [menuDelay] after the release. The field's
/// `onTap` does not hear a press, and a touch on a ranged selection is not
/// one.
///
/// Measured on the iOS 27.2 simulator (text field and text loupe passports).
/// NEAR: iOS plays its haptic twice, 7 to 31 ms apart, which the throttle of
/// [MotionHaptic.selection] keeps to one here; iOS fades the real caret out
/// over 0.15 seconds, here it hides at once; Flutter's floating cursor
/// stands a point taller than the caret and glides onto it in 0.125 seconds
/// where iOS takes about 0.23; iOS shows the menu on one branch of its
/// release whose condition is not measured, here always. Not ported: the
/// floating cursor's ease behind a grabbed caret, the tip projection and the
/// scroll of the text under a finger at its edge.
final class _CaretPress(final GlassEditable<StatefulWidget> _owner)
    extends Interaction {
  /// The delay of a press by the caret: 0.07 seconds.
  static const double nearDelay = 0.07;

  /// The delay of any other press: 0.5 seconds.
  static const double delay = 0.5;

  /// How near the caret a press grabs it, and holds for [nearDelay].
  static const double near = 40;

  /// How long after the release the edit menu shows: 0.2 seconds.
  static const double menuDelay = 0.2;

  static const _travel = TravelLimit.distance(8);

  static final double _doubleTap = kDoubleTapTimeout.inMicroseconds / 1e6;

  /// How far [point] lies from [rect]; 0 inside it.
  static double distanceTo(Rect rect, Offset point) => Offset(
    math.max(0, math.max(rect.left - point.dx, point.dx - rect.right)),
    math.max(0, math.max(rect.top - point.dy, point.dy - rect.bottom)),
  ).distance;

  PointerDownInput? _down;
  double? _due;
  bool _long = false;
  // When the caret is back for sure after a release, and whether the edit
  // menu shows then.
  double? _settleDue;
  bool _menu = false;
  // While a tap's double tap window is open, the time it closes.
  double? _tapWindow;
  bool _recognized = false;

  @override
  bool accepts(PointerDownInput down) =>
      super.accepts(down) &&
      switch (down.kind) {
        PointerDeviceKind.touch ||
        PointerDeviceKind.stylus ||
        PointerDeviceKind.invertedStylus => true,
        _ => false,
      } &&
      _owner._pressesCaret &&
      _owner._onText(down.globalPosition) &&
      !_owner._onSelection(down.globalPosition);

  @override
  double? get nextDue => [_due, _settleDue, _tapWindow].nonNulls.fold<double?>(
    null,
    (earliest, at) => earliest == null ? at : math.min(earliest, at),
  );

  bool _byCaret(PointerDownInput down) {
    final render = _owner._renderEditable;
    final caret = render == null ? null : _owner._caret(render);
    if (render == null || caret == null) return false;
    final local = render.globalToLocal(down.globalPosition);
    final window = _tapWindow;
    return (local - caret.center).distance < near &&
        (window == null || down.contactTime >= window);
  }

  @override
  InteractionUpdate handle(InteractionInput input) {
    final down = _down;
    switch (input) {
      case PointerDownInput():
        if (down != null || !accepts(input)) return InteractionUpdate.none;
        _down = input;
        _recognized = false;
        _menu = false;
        _long = !_byCaret(input);
        _due = input.contactTime + (_long ? delay : nearDelay);
        return advance(input.time);
      case PointerMoveInput()
          when down != null && input.pointer == down.pointer:
        if (_recognized) {
          _owner._pressMoved(input.globalPosition);
          return InteractionUpdate.none;
        }
        if (!_travel.strays(
          down,
          origin: down.position,
          position: input.position,
          regionBox: input.regionBox,
        )) {
          return InteractionUpdate.none;
        }
        return _fail();
      case PointerUpInput() when input.pointer == down?.pointer:
        if (!_recognized) {
          _tapWindow = input.time + _doubleTap;
          return _fail();
        }
        _reset();
        _owner._pressEnded(input.globalPosition);
        _settle(input.time, menu: true);
        return InteractionUpdate.none;
      case PointerCancelInput() when input.pointer == down?.pointer:
        if (!_recognized) return _fail();
        _reset();
        _owner._endPress();
        _settle(input.time, menu: false);
        return const InteractionUpdate(fails: true);
      default:
        return InteractionUpdate.none;
    }
  }

  @override
  InteractionUpdate advance(double time) {
    if (_tapWindow case final window? when time >= window) _tapWindow = null;
    if (_settleDue case final due? when time >= due) {
      _settleDue = null;
      _owner._pressSettled(menu: _menu);
    }
    final due = _due;
    final down = _down;
    if (due == null || down == null || time < due) {
      return InteractionUpdate.none;
    }
    _due = null;
    _recognized = true;
    _owner._pressBegan(down.globalPosition, long: _long);
    return const InteractionUpdate(verdict: .recognized);
  }

  void _settle(double time, {required bool menu}) {
    _settleDue = time + menuDelay;
    _menu = menu;
  }

  InteractionUpdate _fail() {
    _reset();
    return const InteractionUpdate(fails: true);
  }

  void _reset() {
    _down = null;
    _due = null;
    _recognized = false;
  }
}
