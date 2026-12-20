import 'package:flutter/widgets.dart';

/// What a nested scope sets, linked to what each enclosing scope of its kind
/// sets, so its [InheritedTheme.wrap] carries every one of them into a
/// presentation and leaves the scopes the presentation already sees live.
///
/// [InheritedTheme.capture] keeps only the nearest scope of each type
/// between a presenter and its navigator. A scope that stored its merged
/// value would freeze the root's values inside the presentation and lose an
/// outer nested scope; a scope that stores its chain instead re-applies,
/// under the presentation, the settings of every nested scope down to the
/// one the presentation sees ([wrap]), and those re-applied scopes merge
/// with the live one again.
///
/// A scope keeps one chain per build: [owner] is its `State`, which stays the
/// same while the scope stays in the tree, [value] what it sets, and [outer]
/// the chain of the nearest enclosing scope of its kind.
///
/// A scope of an app's own that its presentations carry:
///
/// ```dart
/// class Density extends StatefulWidget {
///   const Density({super.key, required this.scale, required this.child});
///
///   final double scale;
///   final Widget child;
///
///   @override
///   State<Density> createState() => _DensityState();
/// }
///
/// class _DensityState extends State<Density> {
///   @override
///   Widget build(BuildContext context) {
///     final outer = context.dependOnInheritedWidgetOfExactType<_Scope>();
///     return _Scope(
///       chain: InheritedThemeChain(
///         owner: this,
///         value: widget.scale,
///         outer: outer?.chain,
///       ),
///       scale: (outer?.scale ?? 1) * widget.scale,
///       child: widget.child,
///     );
///   }
/// }
///
/// class _Scope extends InheritedTheme {
///   const _Scope({
///     required this.chain,
///     required this.scale,
///     required super.child,
///   });
///
///   final InheritedThemeChain<double> chain;
///   final double scale;
///
///   @override
///   Widget wrap(BuildContext context, Widget child) => chain.wrap(
///     child,
///     seen: context.getInheritedWidgetOfExactType<_Scope>()?.chain,
///     builder: (scale, child) => Density(scale: scale, child: child),
///   );
///
///   @override
///   bool updateShouldNotify(_Scope oldWidget) =>
///       scale != oldWidget.scale || chain != oldWidget.chain;
/// }
/// ```
@immutable
final class const InheritedThemeChain<T>({
  /// The scope's state, which stays the same while the scope stays in the
  /// tree.
  required final State owner,

  /// What the scope sets.
  required final T value,

  /// The chain of the nearest enclosing scope of the same kind, or null at
  /// the outermost.
  final InheritedThemeChain<T>? outer,
}) {
  /// Links [value], set by [owner], inside [outer].
  this;

  /// [child] under a scope made by [builder] for every link of this chain,
  /// from the outermost to this one, down to the scope [seen] (the chain the
  /// presentation's context already sees), which stays as it is.
  ///
  /// With a null [seen], or a chain this one does not pass through, every
  /// link is re-applied.
  Widget wrap(
    Widget child, {
    required InheritedThemeChain<T>? seen,
    required Widget Function(T value, Widget child) builder,
  }) {
    var wrapped = child;
    for (
      InheritedThemeChain<T>? link = this;
      link != null && !identical(link.owner, seen?.owner);
      link = link.outer
    ) {
      wrapped = builder(link.value, wrapped);
    }
    return wrapped;
  }

  @override
  bool operator ==(Object other) =>
      other is InheritedThemeChain<T> &&
      identical(other.owner, owner) &&
      other.value == value &&
      other.outer == outer;

  @override
  int get hashCode => Object.hash(identityHashCode(owner), value, outer);

  @override
  String toString() =>
      'InheritedThemeChain<$T>(${owner.toStringShort()}, $value, $outer)';
}
