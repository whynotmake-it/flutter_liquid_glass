part of 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';

/// What a menu's commands do past opening and closing it: choose a row,
/// open and leave a card, take an early touch, highlight a target, and
/// let the flex and the glow go when the finger lifts.
extension _MenuCommands on MenuMotion {
  void _setHighlight(int? target, int card) {
    if (target == _highlighted && card == _highlightCard) return;
    final from = _targetOf(_highlightCard, _highlighted);
    _highlighted = target;
    _highlightCard = card;
    final to = _targetOf(card, target);
    if (from != null || to != null) {
      _emit(MenuHighlightChanged(now, from, to));
    }
  }

  MenuTarget? _targetOf(int card, int? index) {
    if (index == null) return null;
    final targets = _stack.layoutOf(card).targets;
    return index < targets.length ? targets[index] : null;
  }

  double get _tapOpenDelay => _source is MenuCapsuleSource
      ? _tuning.tapOpenDelay + MenuTuning.barItemTapLag
      : _tuning.tapOpenDelay;

  void _takeEarlyTouch(double t) {
    final pointer = _pointer;
    if (pointer != null && !pointer.fromButton) {
      _setHighlight(rowAt(pointer.position), topCard);
      _touchGlow.pointerDown(t, pointer.position);
    }
    final release = _earlyRelease;
    _earlyRelease = null;
    if (release == null) return;
    final row = rowAt(release.position);
    final target = _targetOf(0, row);
    if (row != null && target != null && target.kind == MenuTargetKind.action) {
      _setHighlight(row, 0);
      at(t + _tuning.actionDelay, (double s) => _activate(s, 0, row));
      at(t + _tuning.earlyCloseDelay, _close);
    } else if (!_onMenu(release.position)) {
      at(t + _tuning.earlyCloseDelay, _close);
    }
  }

  void _activate(double t, int card, int index) {
    final target = _targetOf(card, index);
    if (target == null) return;
    _emit(MenuActivated(t, target, card: card, index: index));
  }

  void _select(double t, int card, int index) {
    final target = _targetOf(card, index);
    if (target == null) return;
    switch (target.kind) {
      case MenuTargetKind.submenu:
        _setHighlight(index, card);
        final delay = card == 0
            ? _tuning.submenuDelay
            : _tuning.deeperSubmenuDelay;
        at(
          t + delay,
          (double s) => _openCard(s, card, index),
          slot: MenuMotion._cardSlot,
        );
      case MenuTargetKind.back:
        _setHighlight(null, card);
        at(t + _tuning.backDelay, _back);
      case MenuTargetKind.action:
        final keep = switch (dismissOnSelect) {
          null => target.keepsOpen,
          final bool dismiss => !dismiss,
        };
        if (keep) {
          _setHighlight(null, card);
          at(
            t + _tuning.keptActionDelay,
            (double s) => _activate(s, card, index),
          );
          return;
        }
        _setHighlight(index, card);
        final delay = card == 0
            ? _tuning.actionDelay
            : _tuning.submenuActionDelay;
        at(t + delay, (double s) => _activate(s, card, index));
        at(
          t + (card == 0 ? _tuning.dismissDelay : _tuning.submenuCloseDelay),
          _close,
        );
    }
  }

  void _openCard(double t, int card, int index) {
    if (_phase != _Phase.opening) return;
    final source = _targetOf(card, index);
    if (source == null || source.kind != MenuTargetKind.submenu) return;
    if (!_stack.open(t, card, index, source)) return;
    _frameMemo = null;
    _setHighlight(null, card + 1);
  }

  void _back(double t) {
    if (_phase != _Phase.opening) return;
    final under = _stack.back(t);
    if (under == null) return;
    _frameMemo = null;
    _setHighlight(null, under);
  }

  void _relax(double t) {
    _flex.up(t);
    for (final card in _stack.all) {
      card.flex.up(t);
    }
    _touchGlow.pointerUp(t);
    if (_pull.target != Offset.zero) {
      _pull.retarget(
        t,
        Offset.zero,
        spring: MenuTuning.previewReturnSpring,
      );
    }
    _frameMemo = null;
  }
}
