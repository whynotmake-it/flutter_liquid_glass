import 'dart:ffi';
import 'dart:io';

import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu_android.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu_ios.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu_linux.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu_macos.dart';
import 'package:apple_liquid_glass/src/foundation/edit_menu_windows.dart';
import 'package:apple_liquid_glass/src/foundation/environment.dart';
import 'package:apple_liquid_glass/src/foundation/keyboard.dart';
import 'package:apple_liquid_glass/src/foundation/platform.dart';
import 'package:apple_liquid_glass/src/foundation/platform.g.dart';
import 'package:apple_liquid_glass/src/foundation/platform_windows.dart';
import 'package:apple_liquid_glass/src/foundation/uikit.g.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:objective_c/objective_c.dart' as objc;

/// The haptics of the platform the app runs on: UIKit's feedback
/// generators on iOS, the Force Touch trackpad on macOS, Flutter's
/// `HapticFeedback` elsewhere and in tests.
MotionHapticPlayer createGlassHapticPlayer() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return const FlutterHapticPlayer();
  }
  if (Platform.isIOS || Platform.isMacOS) return const _NativeHapticPlayer();
  return const FlutterHapticPlayer();
}

/// Plays haptics through the generators of src/ios/glass_haptics.m and
/// src/macos/glass_haptics.m.
///
/// On iOS the generators are made for the app's Flutter view, from the first
/// haptic on.
final class const _NativeHapticPlayer() implements MotionHapticPlayer {
  static bool _attached = false;

  static void _attach() {
    if (_attached || !Platform.isIOS) return;
    final view = _flutterViewOnMainThread();
    if (view == nullptr) return;
    _attached = true;
    glass_haptic_attach(view);
  }

  @override
  void touchBegan() {
    _attach();
    glass_haptic_touch_began();
  }

  @override
  void prepare(MotionHaptic haptic) {
    _attach();
    glass_haptic_prepare(nativeHapticOf(haptic));
  }

  @override
  void play(MotionHaptic haptic, {double intensity = 1}) {
    _attach();
    glass_haptic_play(nativeHapticOf(haptic), intensity);
  }
}

/// [haptic] as src/glass_platform.h numbers it.
@visibleForTesting
GlassNativeHaptic nativeHapticOf(MotionHaptic haptic) => switch (haptic) {
  MotionHaptic.selection => GlassNativeHaptic.GlassNativeHapticSelection,
  MotionHaptic.lightImpact => GlassNativeHaptic.GlassNativeHapticLightImpact,
  MotionHaptic.mediumImpact => GlassNativeHaptic.GlassNativeHapticMediumImpact,
  MotionHaptic.heavyImpact => GlassNativeHaptic.GlassNativeHapticHeavyImpact,
  MotionHaptic.softImpact => GlassNativeHaptic.GlassNativeHapticSoftImpact,
  MotionHaptic.rigidImpact => GlassNativeHaptic.GlassNativeHapticRigidImpact,
  MotionHaptic.success => GlassNativeHaptic.GlassNativeHapticSuccess,
  MotionHaptic.warning => GlassNativeHaptic.GlassNativeHapticWarning,
  MotionHaptic.error => GlassNativeHaptic.GlassNativeHapticError,
};

/// The keyboard phase that [phase], from src/glass_platform.h, stands for.
@visibleForTesting
GlassKeyboardPhase keyboardPhaseOf(GlassNativeKeyboardPhase phase) =>
    switch (phase) {
      GlassNativeKeyboardPhase.GlassNativeKeyboardPhaseHidden =>
        GlassKeyboardPhase.hidden,
      GlassNativeKeyboardPhase.GlassNativeKeyboardPhaseShowing =>
        GlassKeyboardPhase.showing,
      GlassNativeKeyboardPhase.GlassNativeKeyboardPhaseShown =>
        GlassKeyboardPhase.shown,
      GlassNativeKeyboardPhase.GlassNativeKeyboardPhaseHiding =>
        GlassKeyboardPhase.hiding,
    };

/// [behavior] as src/glass_platform.h numbers it.
@visibleForTesting
GlassNativeBarColumnBehavior nativeBarColumnBehaviorOf(
  GlassBarColumnBehavior behavior,
) => switch (behavior) {
  GlassBarColumnBehavior.automatic =>
    GlassNativeBarColumnBehavior.GlassNativeBarColumnBehaviorAutomatic,
  GlassBarColumnBehavior.disabled =>
    GlassNativeBarColumnBehavior.GlassNativeBarColumnBehaviorDisabled,
};

/// The reader of the platform the app runs on: UIKit and its settings on
/// iOS, AppKit's settings on macOS, the settings of user32 and advapi32 on
/// Windows.
GlassPlatformReader createGlassPlatformReader() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return GlassPlatformReader.none;
  }
  if (Platform.isIOS) {
    return GlassPlatformReader(
      settings: _NativeSettingsReader.instance,
      window: _UIKitWindowReader.instance,
      keyboard: _UIKitKeyboardReader.instance,
    );
  }
  if (Platform.isMacOS) {
    return GlassPlatformReader(settings: _NativeSettingsReader.instance);
  }
  if (Platform.isWindows) {
    return const GlassPlatformReader(settings: GlassWindowsSettingsReader());
  }
  return GlassPlatformReader.none;
}

/// The edit menu of the platform the app runs on where Flutter shows none of
/// the platform's own: UIKit's over a read-only field, Android's floating
/// text toolbar, and the context menu of macOS, Windows and Linux.
SystemEditMenu createSystemEditMenu() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return SystemEditMenu.none;
  }
  if (Platform.isIOS) return IOSEditMenu(_flutterViewOnMainThread);
  if (Platform.isAndroid) return AndroidEditMenu();
  if (Platform.isMacOS) return MacEditMenu();
  if (Platform.isWindows) return WindowsEditMenu();
  if (Platform.isLinux) return LinuxEditMenu();
  return SystemEditMenu.none;
}

// Flutter runs Dart on the main thread, which UIKit and AppKit require; an
// app that turns that off gets the derived values.
bool get _onMainThread => glass_is_main_thread() != 0;

bool? _flag(int value) => value < 0 ? null : value != 0;

/// Reads the settings through src/ios/glass_settings.m or
/// src/macos/glass_settings.m, and observes them from the first read on.
final class _NativeSettingsReader._()
    extends ChangeNotifier
    implements GlassSettingsReader {
  static final instance = _NativeSettingsReader._();

  bool _observing = false;

  @override
  GlassPlatformSettings read() {
    if (!_onMainThread) return GlassPlatformSettings.none;
    if (!_observing) {
      _observing = true;
      glass_observe_settings(ObjCBlock_ffiVoid.listener(notifyListeners));
    }
    final tint = glass_tint_amount();
    return GlassPlatformSettings(
      reduceMotion: _flag(glass_reduce_motion()),
      highContrast: _flag(glass_increase_contrast()),
      reduceTransparency: _flag(glass_reduce_transparency()),
      showBorders: _flag(glass_show_borders()),
      prefersCrossFade: _flag(glass_prefers_cross_fade()),
      reduceHighlighting: _flag(glass_reduce_highlighting()),
      glassSliderPosition: tint < 0 ? null : tint,
      prefersReducedResourceUsage: _flag(
        glass_prefers_reduced_resource_usage(),
      ),
    );
  }
}

UIViewController? _controller;

UIViewController? _controllerOnMainThread() {
  if (!_onMainThread) return null;
  return _controller ??= _findController();
}

Pointer<Void> _flutterViewOnMainThread() =>
    _controllerOnMainThread()?.view.ref.pointer.cast() ?? nullptr;

UIViewController? _findController() {
  final engine = PlatformDispatcher.instance.engineId;
  var pointer = engine == null ? nullptr : glass_controller_of_engine(engine);
  if (pointer == nullptr) pointer = glass_controller_of_scenes();
  if (pointer == nullptr) return null;
  return UIViewController.fromPointer(
    pointer.cast(),
    retain: true,
    release: true,
  );
}

/// Reads UIKit's keyboard notifications, and the keyboard's frame through
/// src/ios/glass_keyboard_live.m.
final class _UIKitKeyboardReader._()
    extends ChangeNotifier
    implements GlassKeyboardReader {
  static final instance = _UIKitKeyboardReader._();

  GlassKeyboard? _keyboard;
  bool _observed = false;
  Pointer<GlassKeyboardFrame> _frame = nullptr;

  // From the first read on, each keyboard notification UIKit posts; before
  // the first one nothing, so a keyboard already up at the first read is
  // told by the view insets. A finger dragging the keyboard posts nothing:
  // the probe tells it.
  @override
  GlassKeyboard? read() {
    if (!_onMainThread) return null;
    if (!_observed) {
      _observed = true;
      glass_observe_keyboard(
        ObjCBlock_ffiVoid_ffiDouble_ffiDouble_GlassNativeKeyboardPhase.listener(
          (
            rest,
            seconds,
            phase,
          ) {
            _keyboard = GlassKeyboard(
              phase: keyboardPhaseOf(phase),
              restHeight: rest,
              duration: Duration(microseconds: (seconds * 1e6).round()),
            );
            notifyListeners();
          },
        ),
      );
    }
    return _keyboard;
  }

  @override
  bool track(VoidCallback moved) {
    final controller = _controllerOnMainThread();
    if (controller == null) {
      _untracked('no Flutter view controller on the main thread');
      return false;
    }
    final tracked = objc.autoReleasePool(
      () => glass_keyboard_track(
        controller.view.ref.pointer.cast(),
        ObjCBlock_ffiVoid.listener(moved),
      ),
    );
    switch (tracked) {
      case GlassNativeKeyboardTrack.GlassNativeKeyboardTrackTracked:
        _frame = glass_keyboard_frame();
        return true;
      case GlassNativeKeyboardTrack.GlassNativeKeyboardTrackNoInputView:
        _untracked(
          "Flutter's text input view (FlutterTextInputView) not found",
        );
      case GlassNativeKeyboardTrack.GlassNativeKeyboardTrackAccessoryTaken:
        _untracked(
          "Flutter's text input view has an input accessory view of its own",
        );
    }
    return false;
  }

  static bool _untrackedTold = false;

  // Where tracking is expected, its fallback says so once a process, so a
  // keyboard that follows the view insets is not mistaken for the probe.
  static void _untracked(String reason) {
    if (_untrackedTold) return;
    _untrackedTold = true;
    debugPrint('GlassScope: the keyboard follows the view insets: $reason.');
  }

  @override
  GlassKeyboardReading readFrame() {
    final frame = _frame.ref;
    return GlassKeyboardReading(
      height: frame.height,
      velocity: frame.velocity,
      period: frame.period,
      moving: frame.moving != 0,
      interactive: frame.interactive != 0,
    );
  }

  @override
  void setDismissPoints(List<Offset> points) {
    final coordinates = calloc<Double>(points.length * 2);
    try {
      for (final (i, point) in points.indexed) {
        coordinates[i * 2] = point.dx;
        coordinates[i * 2 + 1] = point.dy;
      }
      glass_keyboard_dismiss_from(coordinates, points.length);
    } finally {
      calloc.free(coordinates);
    }
  }
}

/// One per isolate: UIKit keeps one hinge interaction on the Flutter view,
/// and one answer to the side column, for the whole app.
final class _UIKitWindowReader._()
    extends ChangeNotifier
    implements GlassWindowReader {
  static final instance = _UIKitWindowReader._();

  static final _duo = objc.checkOSVersion(iOS: objc.Version(27, 1, 0));

  bool _hingeWatched = false;
  int _hingeStatus = UIHingeStatus.UIHingeStatusUnknown;

  @override
  GlassPlatformReport read() => objc.autoReleasePool(() {
    final controller = _controllerOnMainThread();
    if (controller == null) return GlassPlatformReport.none;
    final view = controller.view;
    if (_duo && !_hingeWatched) _watchHinge(view);
    final traits = view.traitCollection;
    final bounds = _rectOf(view.bounds);
    final safeArea = view.safeAreaInsets;
    final pad =
        traits.userInterfaceIdiom ==
        UIUserInterfaceIdiom.UIUserInterfaceIdiomPad;
    return GlassPlatformReport.fromUIKit(
      formFactor: switch (traits.userInterfaceIdiom) {
        UIUserInterfaceIdiom.UIUserInterfaceIdiomPhone => GlassFormFactor.phone,
        UIUserInterfaceIdiom.UIUserInterfaceIdiomPad => GlassFormFactor.tablet,
        UIUserInterfaceIdiom.UIUserInterfaceIdiomMac => GlassFormFactor.desktop,
        _ => null,
      },
      horizontalSizeClass: _sizeClassOf(traits.horizontalSizeClass),
      verticalSizeClass: _sizeClassOf(traits.verticalSizeClass),
      barColumnSide: _duo ? _barColumnSideOf(view, traits) : null,
      size: bounds.size,
      safeArea: EdgeInsets.fromLTRB(
        safeArea.left,
        safeArea.top,
        safeArea.right,
        safeArea.bottom,
      ),
      occlusions: _duo
          ? _activeRegions(view, UIViewReservedRegionKind.occlusionRegionKind())
          : const [],
      activeDivisions: _duo
          ? _activeRegions(view, UIViewReservedRegionKind.divisionRegionKind())
          : const [],
      hingeFlat:
          _hingeStatus == UIHingeStatus.UIHingeStatusClosed ||
          _hingeStatus == UIHingeStatus.UIHingeStatusFullyOpen,
      windowRegions: pad
          ? _activeRegions(view, UIViewReservedRegionKind.occlusionRegionKind())
          : const [],
    );
  });

  static GlassSizeClass? _sizeClassOf(int sizeClass) => switch (sizeClass) {
    UIUserInterfaceSizeClass.UIUserInterfaceSizeClassCompact =>
      GlassSizeClass.compact,
    UIUserInterfaceSizeClass.UIUserInterfaceSizeClassRegular =>
      GlassSizeClass.regular,
    _ => null,
  };

  // The edge is leading or trailing in UIKit's direction, which is the
  // system language's, not the Directionality an app sets.
  static GlassBarColumnSide? _barColumnSideOf(
    UIView view,
    UITraitCollection traits,
  ) {
    final leading = switch (traits.verticalBarEdge) {
      UIVerticalBarEdge.UIVerticalBarEdgeLeading => true,
      UIVerticalBarEdge.UIVerticalBarEdgeTrailing => false,
      _ => null,
    };
    if (leading == null) return null;
    const rightToLeftDirection = UIUserInterfaceLayoutDirection
        .UIUserInterfaceLayoutDirectionRightToLeft;
    final rightToLeft =
        view.effectiveUserInterfaceLayoutDirection == rightToLeftDirection;
    return leading != rightToLeft
        ? GlassBarColumnSide.left
        : GlassBarColumnSide.right;
  }

  static List<Rect> _activeRegions(UIView view, UIViewReservedRegionKind kind) {
    final regions = view.reservedRegionsOfKind(
      kind,
      options:
          UIViewReservedRegionQueryOptions.UIViewReservedRegionQueryOptionsNone,
    );
    return [
      for (final object in regions.asDart())
        if (UIViewReservedRegion.as(object) case final region
            when region.isActive)
          _rectOf(region.frame),
    ];
  }

  static Rect _rectOf(objc.CGRect rect) => Rect.fromLTWH(
    rect.origin.x,
    rect.origin.y,
    rect.size.width,
    rect.size.height,
  );

  // The hinge moves at about 30 updates a second; only its status decides
  // anything, so only a new status is reported.
  void _watchHinge(UIView view) {
    _hingeWatched = true;
    final handler =
        ObjCBlock_ffiVoid_UIHingeInteraction_UIHingeInteractionUpdate.listener((
          _,
          update,
        ) {
          final status =
              update.hinge?.status ?? UIHingeStatus.UIHingeStatusUnknown;
          if (status == _hingeStatus) return;
          _hingeStatus = status;
          notifyListeners();
        });
    final interaction = UIHingeInteraction.alloc().initWithUpdateHandler(
      handler,
    );
    glass_install_hinge(
      view.ref.pointer.cast(),
      interaction.ref.pointer.cast(),
    );
  }

  @override
  void setBarColumnBehavior(GlassBarColumnBehavior behavior) {
    final controller = _controllerOnMainThread();
    if (controller == null || !_duo) return;
    glass_set_vertical_bar_behavior(
      controller.ref.pointer.cast(),
      nativeBarColumnBehaviorOf(behavior),
    );
  }
}
