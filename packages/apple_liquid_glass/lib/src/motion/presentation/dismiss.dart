import 'package:flutter/foundation.dart';

/// What asked a presentation to go.
enum DismissTrigger() {
  /// A tap outside the content, on the barrier or on what the presentation
  /// counts as outside.
  outsideTap,

  /// A scroll of what the presentation was shown from, for a presentation
  /// that asks for it (`Presentation.dismissesOnScroll`).
  scroll,

  /// The Escape key (`DismissIntent`).
  escape,

  /// The back button, Android back or `Navigator.maybePop`.
  back,

  /// A screen reader's dismiss action.
  accessibility,

  /// A gesture of the presentation's own, such as a drag down.
  interaction,

  /// Code: `Navigator.pop` or `PresentationRoute.dismiss` with no checks.
  programmatic,
}

/// Which user dismissals a presentation lets through, before the content's
/// `PopScope`s are asked.
///
/// A programmatic dismissal always goes: it is no user trigger, so naming it
/// in a policy changes nothing.
///
/// See also:
///
///  * [DismissTrigger], what asks.
///  * `Presentation.dismiss`, where a presentation gives its policy.
///  * `PopScope`, through which the content has its say.
@immutable
final class DismissPolicy {
  /// Lets every user trigger in `triggers` through.
  const DismissPolicy(Set<DismissTrigger> triggers) : _triggers = triggers;

  const DismissPolicy._all() : _triggers = null;

  /// Every user trigger: a menu, a popover, a sheet.
  static const DismissPolicy all = DismissPolicy._all();

  /// Every user trigger but those from outside the content, a tap outside
  /// and a scroll of what it was shown from: an alert, a page.
  static const DismissPolicy allButOutside = DismissPolicy({
    DismissTrigger.escape,
    DismissTrigger.back,
    DismissTrigger.accessibility,
    DismissTrigger.interaction,
  });

  final Set<DismissTrigger>? _triggers;

  static final Set<DismissTrigger> _everyUser = Set.unmodifiable({
    for (final trigger in DismissTrigger.values)
      if (trigger != DismissTrigger.programmatic) trigger,
  });

  /// The user triggers let through.
  Set<DismissTrigger> get triggers => switch (_triggers) {
    null => _everyUser,
    final given => Set.unmodifiable(given.where(_everyUser.contains)),
  };

  /// Whether [trigger] may dismiss.
  bool allows(DismissTrigger trigger) =>
      trigger == DismissTrigger.programmatic ||
      (_triggers ?? _everyUser).contains(trigger);

  @override
  bool operator ==(Object other) =>
      other is DismissPolicy && setEquals(other.triggers, triggers);

  @override
  int get hashCode => Object.hashAllUnordered(triggers);

  @override
  String toString() {
    if (_triggers == null) return 'DismissPolicy.all';
    final names = [for (final trigger in triggers) trigger.name];
    return 'DismissPolicy({${names.join(', ')}})';
  }
}
