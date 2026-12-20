part of 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';

/// How a menu's content fades, scales and leads as the menu opens and
/// closes.
extension _MenuContentMotion on MenuMotion {
  /// Whether the content is a view of its own that the menu's presentation
  /// moves, as a context menu's is: UIKit draws it beside the morph, not
  /// in it, so it neither rides the shape nor blurs.
  bool get _presentsContent =>
      _attachment != null &&
      _tuning.dim != null &&
      !_reduced &&
      !_cardContainerActive;

  /// How far the presentation stands, 0 at the dismissed layout to 1 at
  /// the menu's frame, past either while its spring rings: the dim's,
  /// which UIKit moves on the same springs in the same animation.
  double get _presentation => _dim.valueAt(now);

  double _presentedScale(double c) =>
      MenuTuning.dismissedScale + (1 - MenuTuning.dismissedScale) * c;

  /// The content's frame as the presentation stands at [c]: the menu's
  /// frame scaled by [MenuTuning.dismissedScale] at 0 about its anchor,
  /// the held view's center brought inside the frame, while the anchor
  /// moves into the held view's frame.
  Rect _presentedFrame(double c) {
    final frame = menuRect;
    final held = _attachment!.held;
    final location = held.center;
    final anchor = Offset(
      math.max(frame.left, math.min(location.dx, frame.right)),
      math.max(frame.top, math.min(location.dy, frame.bottom)),
    );
    final dismissed = Offset(
      math.max(held.left, math.min(anchor.dx, held.right)),
      math.max(held.top, math.min(anchor.dy, held.bottom)),
    );
    final at = Offset.lerp(dismissed, anchor, c)!;
    final scale = _presentedScale(c);
    return Rect.fromLTRB(
      at.dx + (frame.left - anchor.dx) * scale,
      at.dy + (frame.top - anchor.dy) * scale,
      at.dx + (frame.right - anchor.dx) * scale,
      at.dy + (frame.bottom - anchor.dy) * scale,
    );
  }

  double _contentOpacityAt(double t) {
    if (_fading) return _progress.valueAt(t).clamp(0.0, 1.0);
    if (_presentsContent) return _dim.valueAt(t).clamp(0.0, 1.0);
    if (_phase == _Phase.idle) {
      return Ramp.fraction(
        _progress.valueAt(t),
        _tuning.contentFadeStart,
        _tuning.contentFadeEnd,
      );
    }
    return _contentFade.at(_progress.valueAt(t + _tuning.fadeLead));
  }

  // A fresh opening fades from the measured start; a reversed close from
  // where the menu stands.
  void _fadeIn(double t, {required double from, required bool fresh}) {
    final p = _progress.valueAt(t + _tuning.fadeLead);
    _contentFade = Ramp(
      from: from,
      to: 1,
      start: fresh ? _tuning.contentFadeStart : p,
      end: _tuning.contentFadeEnd,
    );
  }

  void _fadeOut(double t, {required double from}) {
    final p = _progress.valueAt(t + _tuning.fadeLead);
    _contentFade = Ramp(
      from: from,
      to: 0,
      start: p,
      end: MenuMotion._closeEnd(p, _tuning.contentCloseFadeEnd),
    );
  }

  double _contentScale(MenuBlob menu) =>
      menu.scale + _tuning.contentKickScale * _relativeKick;

  Rect get _contentRectUnflexed {
    if (_presentsContent) return _presentedFrame(_presentation);
    if (_cardContainerActive) {
      final frame = menuRect;
      final scale = contentScale;
      final at = _source.origin + (frame.topLeft - _source.origin) * scale;
      return Rect.fromLTWH(
        at.dx,
        at.dy,
        frame.width * scale,
        frame.height * scale,
      );
    }
    final menu = _frame.unflexedBlob;
    final frame = menuRect;
    final scale = _contentScale(menu);
    final width = frame.width * scale;
    final height = frame.height * scale;
    final shape = menu.rect;
    final card = _stack.focus;
    if (card != null && !_fading) {
      final f = ((1 - progress) / _tuning.cardCloseCenter).clamp(0.0, 1.0);
      final middle = frame.height / 2;
      final focus = card.top + math.min(card.layout.height, _cap) / 2;
      final anchor = middle + (focus - middle) * f;
      return Rect.fromLTWH(
        shape.center.dx - width / 2,
        shape.center.dy - anchor * scale,
        width,
        height,
      );
    }
    if (frame.height > frame.width) {
      return Rect.fromLTWH(
        shape.center.dx - width / 2,
        shape.top,
        width,
        height,
      );
    }
    return Rect.fromCenter(center: shape.center, width: width, height: height);
  }

  double get _leadingProgress => _phase == _Phase.idle
      ? progress
      : _progress.valueAt(now + _tuning.fadeLead);
}
