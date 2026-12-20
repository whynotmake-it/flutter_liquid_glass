part of 'interaction.dart';

/// The earlier of two due times, either of which may be none.
@internal
double? earliestDue(double? a, double? b) =>
    a == null ? b : (b == null ? a : math.min(a, b));

final class _Exclusive(final Interaction a, final Interaction b)
    extends Interaction {
  this : super(role: a.role);

  @override
  late final Set<InputKind> takes = {...a.takes, ...b.takes};

  @override
  bool get contendsWithControls =>
      a.contendsWithControls || b.contendsWithControls;

  @override
  Set<Axis> get dragAxes => {...a.dragAxes, ...b.dragAxes};

  @override
  bool get pressed => a.pressed || b.pressed;

  @override
  bool get dragged => a.dragged || b.dragged;

  @override
  bool accepts(PointerDownInput down) => a.accepts(down) || b.accepts(down);

  final List<InteractionInput> _waiting = [];
  bool _recognized = false;
  bool _aFailed = false;

  bool get _decided => _recognized || _aFailed;

  InteractionUpdate _fromA(InteractionUpdate update) {
    if (update.recognizes) {
      _recognized = true;
      _waiting.clear();
      return update;
    }
    if (!update.fails) return update;
    _aFailed = true;
    var replayed = InteractionUpdate(verdict: update.verdict);
    for (final input in _waiting) {
      replayed = replayed.then(b.handle(input));
    }
    _waiting.clear();
    return replayed;
  }

  @override
  InteractionUpdate handle(InteractionInput input) {
    if (input is PointerDownInput && _decided) {
      _recognized = false;
      _aFailed = false;
      _waiting.clear();
    }
    if (_aFailed) return b.handle(input);
    if (!_recognized && input is TouchInput) {
      _waiting.add(input);
    }
    return _fromA(a.handle(input));
  }

  @override
  double? get nextDue => _aFailed ? b.nextDue : a.nextDue;

  @override
  InteractionUpdate advance(double time) {
    if (_aFailed) return b.advance(time);
    final update = _fromA(a.advance(time));
    if (!_aFailed) return update;
    return update.then(b.advance(time));
  }
}

final class _Sequenced(final Interaction a, final Interaction b)
    extends Interaction {
  this : super(role: a.role);

  PointerDownInput? _down;
  Offset _latest = Offset.zero;
  Offset _latestGlobal = Offset.zero;
  bool _handedOn = false;

  @override
  Set<InputKind> get takes => a.takes;

  @override
  bool get contendsWithControls =>
      a.contendsWithControls || b.contendsWithControls;

  @override
  Set<Axis> get dragAxes => a.dragAxes;

  @override
  bool get pressed => a.pressed || b.pressed;

  @override
  bool get dragged => a.dragged || b.dragged;

  @override
  bool accepts(PointerDownInput down) => a.accepts(down);

  InteractionUpdate _fromA(InteractionUpdate update, double time) {
    final down = _down;
    if (!update.recognizes || _handedOn || down == null) return update;
    _handedOn = true;
    return update.then(
      b.handle(
        down.continued(
          time: time,
          position: _latest,
          globalPosition: _latestGlobal,
        ),
      ),
    );
  }

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput():
        _down = input;
        _latest = input.position;
        _latestGlobal = input.globalPosition;
        _handedOn = false;
        return _fromA(a.handle(input), input.time);
      case PointerMoveInput(:final position, :final globalPosition) ||
          PointerUpInput(:final position, :final globalPosition):
        _latest = position;
        _latestGlobal = globalPosition;
      default:
    }
    final fromA = _fromA(a.handle(input), input.time);
    if (!_handedOn || input is! TouchInput) {
      return fromA;
    }
    final handed = fromA.then(b.handle(input));
    if (input is PointerUpInput || input is PointerCancelInput) {
      _down = null;
      _handedOn = false;
    }
    return handed;
  }

  @override
  double? get nextDue =>
      _handedOn ? earliestDue(a.nextDue, b.nextDue) : a.nextDue;

  // The first interaction runs its reactions one due at a time, so the
  // hand-off carries the time of the reaction that recognized, not of an
  // earlier one overdue in the same advance.
  @override
  InteractionUpdate advance(double time) {
    var fromA = InteractionUpdate.none;
    var due = a.nextDue;
    while (due != null && due <= time) {
      fromA = fromA.then(_fromA(a.advance(due), due));
      final next = a.nextDue;
      if (next != null && next <= due) break;
      due = next;
    }
    if (!_handedOn) return fromA;
    final dueB = b.nextDue;
    if (dueB == null || dueB > time) return fromA;
    return fromA.then(b.advance(time));
  }
}
