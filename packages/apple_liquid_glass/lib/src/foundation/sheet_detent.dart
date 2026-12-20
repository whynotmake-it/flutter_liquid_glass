import 'package:apple_liquid_glass/src/foundation/environment.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

/// Computes a custom detent's value from what its [context] says of the
/// sheet's room: a height in points, or null to make the detent inactive.
///
/// UIKit: the resolver of `UISheetPresentationController.Detent.custom`.
typedef GlassSheetDetentResolver = double? Function(
  GlassSheetDetentContext context,
);

/// What a custom detent's resolver reads: the room the sheet has, the size
/// classes of its window and the values of the sheet's other detents.
///
/// UIKit: `UISheetPresentationControllerDetentResolutionContext`.
///
/// See also:
///
///  * [GlassSheetDetent.custom], whose resolver it is handed.
@immutable
final class const GlassSheetDetentContext({
  /// The largest value a detent can have: the container's height less its
  /// top and bottom safe areas, as UIKit's `maximumDetentValue`.
  required final double maximum,

  /// The size of the container the sheet is laid out in.
  required final Size container,

  /// The value a detent of the sheet has in this context, or null where it
  /// is an inactive custom detent, as UIKit's `resolvedValueInContext:`.
  ///
  /// A custom detent that reads its own value back through it, itself or
  /// through another, asserts in debug and reads null.
  required final double? Function(GlassSheetDetent detent) resolvedValueOf,

  /// How much room the sheet's window has across.
  final GlassSizeClass horizontalSizeClass = GlassSizeClass.compact,

  /// How much room the sheet's window has from top to bottom.
  final GlassSizeClass verticalSizeClass = GlassSizeClass.regular,
}) {
  /// Creates a context.
  this;
}

/// A height a sheet rests at, after UISheetPresentationController.Detent.
///
/// A detent's value is the height of the sheet above the bottom safe
/// area; the sheet itself extends under it to the screen's edge. The
/// largest possible value, the "maximum", is the container height minus
/// the top and bottom safe areas, the room UIKit hands a custom detent's
/// resolver.
///
/// See also:
///
///  * `SheetLayout`, which lists a sheet's detents.
///  * `GlassSheet`, the widget that rests at them.
@immutable
class GlassSheetDetent {
  const GlassSheetDetent._(this._kind, this._value)
    : _resolver = null,
      _identifier = null;

  /// A detent whose value [resolver] computes from its context, as UIKit's
  /// `.custom(identifier:resolver:)`: the room the sheet has, the window's
  /// size classes and the values of other detents. A null value makes the
  /// detent inactive: the sheet does not rest there until it answers a
  /// height again, and meanwhile rests at the active detent nearest its
  /// height. Detents with the same `identifier` are the same detent (null
  /// compares the resolver).
  ///
  /// NEAR: which detent a sheet shows while the one it rested at is
  /// inactive is not measured.
  const GlassSheetDetent.custom(
    GlassSheetDetentResolver resolver, {
    this._identifier,
  }) : _kind = _DetentKind.custom,
       _value = 0,
       _resolver = resolver;

  /// A detent [value] points tall, clamped to the maximum.
  const GlassSheetDetent.height(double value)
    : this._(_DetentKind.height, value);

  /// A detent at [fraction] of the maximum.
  const GlassSheetDetent.fraction(double fraction)
    : this._(_DetentKind.fraction, fraction);

  /// A detent as tall as the sheet's content (SwiftUI
  /// `presentationSizing(.fitted)`), up to the maximum.
  ///
  /// The sheet lays its content out with a loose height and rests it at
  /// the top; content that scrolls fills the maximum instead. Until the
  /// content has laid out once the detent is the maximum.
  static const fitted = GlassSheetDetent._(_DetentKind.fitted, 0);

  /// UIKit's medium detent: 0.56 of the maximum in a container taller than
  /// 568 points, else 0.63.
  static const medium = GlassSheetDetent._(_DetentKind.medium, 0);

  /// UIKit's large detent: the whole maximum.
  ///
  /// A sheet at the large detent docks to the screen edges and turns opaque.
  static const large = GlassSheetDetent._(_DetentKind.large, 1);

  /// The medium detent as a fraction of the maximum, in a container taller
  /// than [_shortContainer].
  ///
  /// Measured: 435.68 of 778 on a 402 x 874 screen (sheets passport,
  /// "Spec - motion").
  static const double _mediumFraction = 0.56;

  /// The medium detent as a fraction of the maximum in a container
  /// [_shortContainer] points tall or less.
  ///
  /// Measured: UIKit's medium detent in a container up to 568 points tall.
  static const double _shortMediumFraction = 0.63;

  /// The container height, in points, up to which the medium detent takes
  /// [_shortMediumFraction].
  ///
  /// Measured: UIKit's medium detent in a container up to 568 points tall.
  static const double _shortContainer = 568;

  final _DetentKind _kind;
  final double _value;
  final GlassSheetDetentResolver? _resolver;
  final Object? _identifier;

  // The custom detents whose resolvers run, which a resolver that reads
  // itself back meets again.
  static final Set<GlassSheetDetent> _resolving = {};

  /// Whether this detent follows the height of the sheet's content.
  bool get isFitted => _kind == _DetentKind.fitted;

  /// Whether this is the full-height detent that docks the sheet.
  bool get isLarge => _kind == _DetentKind.large;

  /// The detent's value in [context], up to its maximum, or null where a
  /// [GlassSheetDetent.custom] detent is inactive; a [fitted] detent takes
  /// the content's [fittedHeight], the maximum while it is unknown.
  double? valueIn(GlassSheetDetentContext context, {double? fittedHeight}) {
    final maximum = context.maximum;
    return switch (_kind) {
      _DetentKind.large => maximum,
      _DetentKind.medium =>
        maximum *
            (context.container.height <= _shortContainer
                ? _shortMediumFraction
                : _mediumFraction),
      _DetentKind.fraction => maximum * _value.clamp(0.0, 1.0),
      _DetentKind.height => _value.clamp(0.0, maximum),
      _DetentKind.custom => _custom(context),
      _DetentKind.fitted => (fittedHeight ?? maximum).clamp(0.0, maximum),
    };
  }

  double? _custom(GlassSheetDetentContext context) {
    final fresh = _resolving.add(this);
    assert(
      fresh,
      'The custom GlassSheetDetent $this reads its own value back through '
      'resolvedValueOf.',
    );
    if (!fresh) return null;
    try {
      return _resolver!(context)?.clamp(0.0, context.maximum);
    } finally {
      _resolving.remove(this);
    }
  }

  @override
  bool operator ==(Object other) =>
      other is GlassSheetDetent &&
      other._kind == _kind &&
      other._value == _value &&
      (_kind != _DetentKind.custom ||
          (_identifier == null
              ? other._identifier == null && other._resolver == _resolver
              : other._identifier == _identifier));

  @override
  int get hashCode => Object.hash(
    _kind,
    _value,
    _kind == _DetentKind.custom ? (_identifier ?? _resolver) : null,
  );

  @override
  String toString() => switch (_kind) {
    _DetentKind.large => 'GlassSheetDetent.large',
    _DetentKind.medium => 'GlassSheetDetent.medium',
    _DetentKind.fraction => 'GlassSheetDetent.fraction($_value)',
    _DetentKind.height => 'GlassSheetDetent.height($_value)',
    _DetentKind.custom => 'GlassSheetDetent.custom(${_identifier ?? ''})',
    _DetentKind.fitted => 'GlassSheetDetent.fitted',
  };
}

/// The package's own reads of a [GlassSheetDetent], left out of the
/// library's exports.
@internal
extension GlassSheetDetentInternal on GlassSheetDetent {
  /// The detent's value for a [maximum] value; a [GlassSheetDetent.fitted]
  /// detent takes the content's [fittedHeight], the maximum while it is
  /// unknown, and [GlassSheetDetent.medium] the height of its container,
  /// [containerHeight], taller than 568 points where it is not given.
  ///
  /// A [GlassSheetDetent.custom] detent answers in a context of [maximum]
  /// with a container of no width, [containerHeight] tall (unbounded where
  /// it is not given), and 0 where it is inactive;
  /// [GlassSheetDetent.valueIn] resolves it in a sheet's own context.
  double resolve(
    double maximum, {
    double? fittedHeight,
    double? containerHeight,
  }) {
    late final GlassSheetDetentContext context;
    context = GlassSheetDetentContext(
      maximum: maximum,
      container: Size(0, containerHeight ?? double.infinity),
      resolvedValueOf: (detent) =>
          detent.valueIn(context, fittedHeight: fittedHeight),
    );
    return valueIn(context, fittedHeight: fittedHeight) ?? 0;
  }
}

enum _DetentKind() {
  height,
  fraction,
  medium,
  large,
  custom,
  fitted,
}
