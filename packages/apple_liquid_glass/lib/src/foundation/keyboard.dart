import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/media.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What the software keyboard is doing.
enum GlassKeyboardPhase() {
  /// Off the screen.
  hidden,

  /// On its way in.
  showing,

  /// At rest on the screen.
  shown,

  /// On its way out.
  hiding,

  /// Following a finger that drags it down, until the finger lets go; see
  /// [GlassKeyboardDismissRegion].
  interactive,
}

/// The software keyboard as the platform reports it: what it is doing, the
/// height it rests at or heads to over the bottom of the screen, and how
/// long its move takes.
///
/// UIKit: `keyboardWillShowNotification` and its kin, with
/// `frameEndUserInfoKey` and `animationDurationUserInfoKey`, and
/// `UIKeyboardLayoutGuide` for [heightOf]. Flutter:
/// `MediaQueryData.viewInsets`, which follows the keyboard frame by frame.
///
/// ```dart
/// final keyboard = GlassKeyboard.of(context);
/// if (keyboard.phase == GlassKeyboardPhase.showing) {
///   // Lay out for keyboard.restHeight, over keyboard.duration.
/// }
/// ```
///
/// On iOS the outermost `GlassPlatformScope` reads UIKit's keyboard
/// notifications, so the height a keyboard heads to is known as it starts
/// to move, before the view insets follow it. Elsewhere, and in tests, it is
/// derived from the [MediaQuery]'s bottom view inset: [restHeight] is the
/// inset now, and the keyboard is [GlassKeyboardPhase.shown] while the inset
/// is above zero.
///
/// See also:
///
///  * [GlassKeyboardDismissRegion], which lets a drag pull it down.
///  * `GlassInsets.paddingAboveKeyboardOf`, the safe area above it.
///  * `GlassPlatformScope`, which reads it on iOS.
@immutable
final class const GlassKeyboard({
  /// What the keyboard is doing.
  final GlassKeyboardPhase phase = GlassKeyboardPhase.hidden,

  /// The height the keyboard rests at, or heads to while it moves, over the
  /// bottom of the screen, or of the box [GlassKeyboard.of] reads it in:
  /// zero while it hides, and the open height while a finger drags it.
  final double restHeight = 0,

  /// How long the keyboard's present move takes; zero when the platform
  /// gives no time.
  final Duration duration = Duration.zero,
}) {
  /// Describes a keyboard.
  this;

  /// The keyboard as the platform reports it above [context], where it
  /// comes to rest in the terms of the box [context] lays out in, as
  /// [heightOf] tells where it stands; or as [heightOf] tells it where
  /// nothing reports it.
  factory GlassKeyboard.of(BuildContext context) {
    final reported = context
        .dependOnInheritedWidgetOfExactType<_GlassKeyboardInherited>()
        ?.keyboard;
    if (reported != null) return reported;
    final inset = heightOf(context);
    return inset > 0
        ? GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: inset)
        : hidden;
  }

  /// How far the keyboard reaches over the bottom of the box [context] lays out
  /// in, in this frame: the [MediaQuery]'s bottom view inset, which rebuilds
  /// [context] as it moves.
  ///
  /// As UIKit's `keyboardLayoutGuide`, it is the keyboard in the box's own
  /// terms: a container whose box does not end at the view's bottom writes
  /// the keyboard for its content with a [GlassKeyboardInsets], as a sheet
  /// does with the part of the keyboard over it, and one that keeps its
  /// content clear of the keyboard writes zero.
  ///
  /// At the view it is the inset Flutter's engine eases along the
  /// keyboard's own curve. A finger that drags the keyboard down
  /// ([GlassKeyboardDismissRegion]) moves no inset of the engine's: they
  /// stay at the open height until the finger lets go. So on iOS the
  /// outermost `GlassPlatformScope` puts the keyboard's height in each
  /// frame, read off a probe that rides on the keyboard's top, into the
  /// bottom view inset below it from the drag until the keyboard rests
  /// where the engine's inset stands again, and the bottom padding with it,
  /// so every widget that reads the insets follows the finger. Where
  /// Flutter's text input view is not found the inset stays the engine's.
  static double heightOf(BuildContext context) =>
      MediaQuery.maybeViewInsetsOf(context)?.bottom ?? 0;

  /// No keyboard.
  static const hidden = GlassKeyboard();

  /// Whether any of the keyboard is on the screen or on its way there.
  bool get isVisible => phase != GlassKeyboardPhase.hidden;

  /// This keyboard in [phase].
  GlassKeyboard inPhase(GlassKeyboardPhase phase) => GlassKeyboard(
    phase: phase,
    restHeight: restHeight,
    duration: duration,
  );

  @override
  bool operator ==(Object other) =>
      other is GlassKeyboard &&
      other.phase == phase &&
      other.restHeight == restHeight &&
      other.duration == duration;

  @override
  int get hashCode => Object.hash(phase, restHeight, duration);

  @override
  String toString() =>
      'GlassKeyboard(${phase.name}, rests at $restHeight, over $duration)';
}

/// Gives [child] the keyboard in the terms of its own box: how far it
/// reaches over the box's bottom in this frame ([height], the bottom view
/// inset [GlassKeyboard.heightOf] reads) and where it comes to rest there
/// ([restHeight], which [GlassKeyboard.of] reads while the platform reports
/// the keyboard), written together so they cannot disagree.
///
/// UIKit: a view's `keyboardLayoutGuide`, which a view whose bottom is not
/// the window's reads in its own terms. Flutter:
/// `MediaQuery.removeViewInsets`, which writes the inset alone.
///
/// A container whose box does not end where the view does writes it for its
/// content: a sheet gives the part of the keyboard over it, and a container
/// that keeps its content clear of the keyboard, as a page that resizes for
/// it, gives zero for both. A `GlassKeyboardGuide` below rides the keyboard
/// to the container's rest height, not the screen's.
///
/// The keyboard's phase and the length of its move, and whether a finger
/// drags it, come from above.
///
/// ```dart
/// GlassKeyboardInsets(
///   height: math.max(0, GlassKeyboard.heightOf(context) - lift),
///   restHeight: math.max(0, GlassKeyboard.of(context).restHeight - lift),
///   child: panel,
/// )
/// ```
class const GlassKeyboardInsets({
  /// How far the keyboard reaches over the bottom of [child]'s box in this
  /// frame.
  required final double height,

  /// Where the keyboard comes to rest over the bottom of [child]'s box, or
  /// heads to while it moves.
  required final double restHeight,

  /// The subtree that reads the keyboard in these terms.
  required final Widget child,

  /// The media [child] reads apart from the keyboard, or null for the
  /// enclosing [MediaQuery]'s. Its bottom view inset becomes [height].
  ///
  /// Given, its padding stays as given: a container that writes the padding
  /// its content keeps beside the keyboard writes it here, in the same
  /// [MediaQuery]. Left null, the bottom padding is what the enclosing one
  /// keeps with no keyboard less [height], as Flutter takes the inset out
  /// of the view padding.
  final MediaQueryData? data,
  super.key,
}) extends StatelessWidget {
  /// Gives [child] the keyboard [height] and [restHeight] over its box.
  this;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_GlassKeyboardInherited>();
    final keyboard = scope?.keyboard;
    final Widget reported = _GlassKeyboardInherited(
      keyboard: keyboard == null || keyboard.restHeight == restHeight
          ? keyboard
          : GlassKeyboard(
              phase: keyboard.phase,
              restHeight: restHeight,
              duration: keyboard.duration,
            ),
      dragged: scope?.dragged ?? false,
      child: child,
    );
    final given = data;
    if (given == null &&
        (MediaQuery.maybeViewInsetsOf(context)?.bottom ?? 0) == height) {
      return reported;
    }
    final media = given ?? MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: given != null
            ? null
            : media.padding.copyWith(
                bottom: math.max(
                  0,
                  media.bottomPaddingWithoutKeyboard - height,
                ),
              ),
        viewInsets: media.viewInsets.copyWith(bottom: height),
      ),
      child: reported,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('height', height))
      ..add(DoubleProperty('restHeight', restHeight));
  }
}

/// Whether what rides on the keyboard at [context] follows its height in each
/// frame rather than where it heads: nothing reports the keyboard there, or a
/// finger drags it, or a finger's drag moved it and it has not come to rest
/// since. The platform announces none of these moves.
@internal
bool followsKeyboardHeight(BuildContext context) {
  final scope = context
      .dependOnInheritedWidgetOfExactType<_GlassKeyboardInherited>();
  final keyboard = scope?.keyboard;
  return keyboard == null ||
      scope!.dragged ||
      keyboard.phase == GlassKeyboardPhase.interactive;
}

/// How a scroll view lets the software keyboard go as a finger drags it.
///
/// UIKit: `UIScrollView.KeyboardDismissMode`. Flutter:
/// `ScrollViewKeyboardDismissBehavior`, which has no [interactive].
enum GlassKeyboardDismissBehavior() {
  /// A drag leaves the keyboard.
  manual,

  /// The keyboard hides as a drag starts to scroll.
  onDrag,

  /// The keyboard follows a finger that drags down into it, and hides once
  /// the finger lets go low enough or fast enough; see
  /// [GlassKeyboardDismissRegion].
  interactive,
}

/// How long UIKit's notifications say the keyboard takes to show or hide,
/// as measured on the iOS 27.2 simulator.
const Duration glassKeyboardDuration = Duration(microseconds: 383333);

/// The keyboard's frame as the platform reads it in one display frame, off
/// a probe that rides on the keyboard's top.
///
/// The outermost `GlassPlatformScope` reads one in each display frame while
/// the keyboard moves (`GlassKeyboardReader.readFrame`), and follows a
/// finger's drag through it, which no notification announces.
@immutable
final class const GlassKeyboardReading({
  /// The keyboard's height over the bottom of the view, in points.
  required final double height,

  /// How fast [height] changes, in points a second.
  final double velocity = 0,

  /// The display's frame period, in seconds.
  final double period = 1 / 60,

  /// Whether [height] changes.
  final bool moving = false,

  /// Whether a finger drags the keyboard.
  final bool interactive = false,
}) {
  /// A reading of the given values.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassKeyboardReading &&
      other.height == height &&
      other.velocity == velocity &&
      other.period == period &&
      other.moving == moving &&
      other.interactive == interactive;

  @override
  int get hashCode =>
      Object.hash(height, velocity, period, moving, interactive);

  @override
  String toString() =>
      'GlassKeyboardReading(height: $height, velocity: $velocity, '
      'period: $period, moving: $moving, interactive: $interactive)';
}

/// Where a finger drags the keyboard, its height in each frame, which the
/// engine's view insets do not follow, published on the motion clock for
/// the `GlassPlatformScope` to put into the view insets below it; and where
/// touches on a [GlassKeyboardDismissRegion] landed, told to the platform
/// through [arm].
///
/// Flutter's engine eases the view insets along the keyboard's own curve,
/// timed to the frame it draws, so they stand where the keyboard does
/// through every move UIKit announces (measured against the keyboard on the
/// iOS 27.2 simulator within a few points, a little ahead of the probe). A
/// drag announces nothing: the insets stay at the open height until the
/// finger lets go, then ease from there. So [height] is null, and the
/// insets tell the height, until a drag moves the keyboard; from then on it
/// is the probe's, until the keyboard rests where the insets stand again.
/// Whether a finger drags it ([interactive]) is the probe's alone too.
///
/// The platform starts reading the keyboard ([start]) the first time a
/// [GlassKeyboardDismissRegion] is laid below the scope, not before: no
/// drag moves the keyboard but one that landed on a region, and on iOS the
/// probe is an input accessory view added to Flutter's text input view.
@internal
final class GlassKeyboardTracking({
  /// The clock the height publishes on.
  required final MotionClock clock,

  /// Reads the keyboard's latest frame.
  required final GlassKeyboardReading Function() read,

  /// The keyboard as its notifications last told it.
  required final GlassKeyboard? Function() rest,

  /// The view's bottom inset now, in logical pixels.
  required final double Function() inset,

  /// Tells the platform where the touches that may drag the keyboard down
  /// landed, in the view's logical pixels.
  required final void Function(List<Offset> points) arm,

  /// Starts the platform's reading of the keyboard frame by frame; false
  /// where it cannot, and the view insets alone tell the keyboard's height.
  /// Called once, when the first [GlassKeyboardDismissRegion] is laid.
  required final bool Function() start,
}) {
  /// Tracks the keyboard on [clock].
  this
    : height = MotionSignal<double?>(null, clock: clock),
      interactive = MotionSignal<bool>(false, clock: clock);

  /// The keyboard's height in this frame where it differs from the view
  /// insets', or null.
  final MotionSignal<double?> height;

  /// Whether a finger drags the keyboard, as the latest frame read says.
  final MotionSignal<bool> interactive;

  final _armed = <int, Offset>{};
  VoidCallback? _cancel;
  bool? _tracks;

  /// Whether the platform reads the keyboard frame by frame: null until a
  /// [GlassKeyboardDismissRegion] is laid, then [start]'s answer.
  bool? get tracks => _tracks;

  bool _start() => _tracks ??= start();

  /// Looks at the keyboard in the coming frame, and in each frame after
  /// while a drag moves it: the keyboard or the view insets moved.
  void moved() {
    if (_tracks != true || _cancel != null) return;
    _cancel = clock.schedule(clock.frameTime, _step);
  }

  void _step(double _) {
    _cancel = null;
    final reading = read();
    final now = clock.frameTime;
    final double? next;
    if (reading.interactive) {
      next = heightAhead(reading, rest());
    } else if (height.value == null ||
        !reading.moving && (inset() - reading.height).abs() <= 0.5) {
      next = null;
    } else {
      next = heightAhead(reading, rest());
    }
    if (next != height.value) height.write(now, next);
    if (reading.interactive != interactive.value) {
      interactive.write(now, reading.interactive);
    }
    if (reading.moving && next != null) {
      _cancel = clock.schedule(now + 1e-6, _step);
    }
  }

  /// The height [reading] puts on the screen a frame later, kept between
  /// where the keyboard stands and where [keyboard] says it heads; a finger
  /// may drag it anywhere below its open height.
  @visibleForTesting
  static double heightAhead(
    GlassKeyboardReading reading,
    GlassKeyboard? keyboard,
  ) {
    final now = reading.height;
    if (!reading.moving) return now;
    final ahead = now + reading.velocity * reading.period;
    final rest = keyboard?.restHeight ?? now;
    if (reading.interactive) return ahead.clamp(0, math.max(now, rest));
    return ahead.clamp(math.min(now, rest), math.max(now, rest));
  }

  void _arm(int pointer, Offset position) {
    _armed[pointer] = position;
    arm(_armed.values.toList(growable: false));
  }

  void _disarm(int pointer) {
    if (_armed.remove(pointer) == null) return;
    arm(_armed.values.toList(growable: false));
  }

  /// Stops stepping.
  void dispose() {
    _cancel?.call();
    _cancel = null;
  }
}

/// Gives the subtree the keyboard the platform reports and, where the
/// platform tracks it, its height in each frame.
@internal
class const GlassKeyboardScope({
  /// The keyboard as the platform reports it, or null where it reports none.
  required final GlassKeyboard? keyboard,

  /// The keyboard's height in each frame, or null where the platform does
  /// not track it.
  required final GlassKeyboardTracking? tracking,

  /// The subtree.
  required final Widget child,

  /// Whether a finger's drag moved the keyboard away from where the view
  /// insets stand, until it rests there again: its height in each frame is
  /// then the platform's, which no notification announces.
  final bool dragged = false,
  super.key,
}) extends StatelessWidget {
  /// Gives [child] [keyboard] and [tracking].
  this;

  @override
  Widget build(BuildContext context) {
    final tracking = this.tracking;
    final inner = _GlassKeyboardInherited(
      keyboard: keyboard,
      dragged: dragged,
      child: child,
    );
    if (tracking == null) return inner;
    return _GlassKeyboardTrackingInherited(
      tracking: tracking,
      dismisses: tracking.tracks ?? true,
      child: inner,
    );
  }

  /// Whether a [GlassKeyboardDismissRegion] laid below [context] lets a
  /// finger drag the keyboard down: under a `GlassPlatformScope` that reads
  /// a keyboard, until the platform answers that it cannot track it (on iOS,
  /// when Flutter's text input view has an accessory of its own). False
  /// elsewhere, where a region does nothing. [context] rebuilds when it
  /// changes.
  static bool dismissesOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_GlassKeyboardTrackingInherited>()
          ?.dismisses ??
      false;
}

class const _GlassKeyboardInherited({
  required final GlassKeyboard? keyboard,
  required final bool dragged,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_GlassKeyboardInherited oldWidget) =>
      keyboard != oldWidget.keyboard || dragged != oldWidget.dragged;
}

class const _GlassKeyboardTrackingInherited({
  required final GlassKeyboardTracking tracking,
  required final bool dismisses,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_GlassKeyboardTrackingInherited oldWidget) =>
      !identical(tracking, oldWidget.tracking) ||
      dismisses != oldWidget.dismisses;
}

/// Lets a finger that starts a drag on [child] pull the software keyboard
/// down, as UIKit's interactive keyboard dismissal does under a scroll view:
/// the keyboard follows the finger once it reaches the keyboard's top, and
/// hides when the finger lets go low enough or fast enough, or rises back.
///
/// UIKit: `UIScrollView.KeyboardDismissMode.interactive`. `GlassContentScroll`
/// puts one around its scroll view for
/// [GlassKeyboardDismissBehavior.interactive].
///
/// On iOS under a `GlassPlatformScope` a pan of UIKit's lies on the Flutter
/// view beside Flutter's own touches and begins only for a touch that landed
/// here; the widgets under the finger keep receiving it as before, so a
/// scroll view keeps scrolling. [GlassKeyboard.heightOf] follows the
/// keyboard as it moves. Elsewhere it does nothing.
///
/// The first region laid on iOS installs what the drag needs, once for the
/// app's life: that pan, and a probe of no height that rides on the
/// keyboard's top as the input accessory view of Flutter's text input view
/// (`FlutterTextInputView`), through a method added to that class at run
/// time. An app that lays no region installs nothing. Where that view has
/// an accessory of its own, nothing is installed and the region does
/// nothing. It installs when laid rather than when touched: UIKit picks the
/// gesture recognizers of a touch as it lands, so a pan laid then would miss
/// it.
///
/// See also:
///
///  * [GlassKeyboardDismissBehavior], how a scroll view asks for it.
///  * [GlassKeyboard], the keyboard it moves.
///  * `GlassContentScroll`, which puts one around its scroll view.
class const GlassKeyboardDismissRegion({super.child, super.key})
    extends SingleChildRenderObjectWidget {
  /// Lets a drag that starts on [child] pull the keyboard down.
  this;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderKeyboardDismissRegion(_trackingOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderKeyboardDismissRegion).tracking = _trackingOf(
        context,
      );

  static GlassKeyboardTracking? _trackingOf(BuildContext context) => context
      .getInheritedWidgetOfExactType<_GlassKeyboardTrackingInherited>()
      ?.tracking;
}

class _RenderKeyboardDismissRegion(var GlassKeyboardTracking? _tracking)
    extends RenderProxyBoxWithHitTestBehavior {
  this : super(behavior: HitTestBehavior.translucent);

  final _down = <int>{};

  GlassKeyboardTracking? get tracking => _tracking;
  set tracking(GlassKeyboardTracking? value) {
    if (identical(value, _tracking)) return;
    _releaseAll();
    _tracking = value;
    if (attached) value?._start();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _tracking?._start();
  }

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    final tracking = _tracking;
    if (tracking == null) return;
    switch (event) {
      case PointerDownEvent(kind: PointerDeviceKind.touch)
          when tracking.tracks ?? false:
        _down.add(event.pointer);
        tracking._arm(event.pointer, event.position);
      case PointerUpEvent() || PointerCancelEvent():
        if (_down.remove(event.pointer)) tracking._disarm(event.pointer);
      default:
    }
  }

  void _releaseAll() {
    final tracking = _tracking;
    if (tracking != null) _down.forEach(tracking._disarm);
    _down.clear();
  }

  @override
  void detach() {
    _releaseAll();
    super.detach();
  }
}
