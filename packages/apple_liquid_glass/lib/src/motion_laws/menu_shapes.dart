part of 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';

/// The shapes a menu's frame draws as it morphs: the blob it grows out of
/// and shrinks into, its stretch under a finger and its flex.
extension _MenuShapes on MenuMotion {
  MenuBlob _blobFor(
    _MenuFrame of,
    Rect frame, {
    required MenuFlexShape flex,
    double parentScale = 1,
  }) {
    if (_fading) {
      return _fadingBlobFor(of, frame, parentScale: parentScale, flex: flex);
    }
    if (_attachment != null) {
      return _attachedBlobFor(of, frame, parentScale: parentScale, flex: flex);
    }
    final p = _progress.valueAt(of.time);
    final w = frame.width;
    final h = frame.height;
    final s0 = 0.5 * _source.height / math.max(w, h);
    final scale = s0 + (1 - s0) * p;
    final localHeight = w + (h - w) * p;
    final from = _source.origin;
    final to = frame.center;
    final center = Offset(
      from.dx + (to.dx - from.dx) * p + flex.shift.dx,
      from.dy + (to.dy - from.dy) * p + _side * of.menuKick + flex.shift.dy,
    );
    return MenuBlob(
      rect: Rect.fromCenter(
        center: center,
        width: w * scale + flex.width,
        height: localHeight * scale + flex.height,
      ),
      radius: _localRadius(p, localHeight, h, of.time) * parentScale * scale,
      scale: scale,
      localSize: Size(w, localHeight),
    );
  }

  /// The shape of a menu that fades in place: [frame], flexed by the
  /// finger on it, at full size, slid toward the source by
  /// [MenuReducedMotion.closeSlide] as far as it has faded.
  MenuBlob _fadingBlobFor(
    _MenuFrame of,
    Rect frame, {
    required double parentScale,
    required MenuFlexShape flex,
  }) {
    final faded = 1 - _progress.valueAt(of.time).clamp(0.0, 1.0);
    final slide = -_side * _tuning.reduced.closeSlide * faded;
    final rect = flexedRect(frame, flex).shift(Offset(0, slide));
    final radius =
        math.min(_tuning.cornerRadius, frame.height / 2) * parentScale;
    return MenuBlob(
      rect: rect,
      radius: math.max(
        0,
        math.min(radius, math.min(rect.width, rect.height) / 2),
      ),
      scale: 1,
      localSize: frame.size,
    );
  }

  /// A context menu's shape: the held view's size
  /// ([MenuAttachment.originSize]) turning into [frame]'s, flexed by the
  /// finger on it, while the whole grows from [MenuAttachment.originScale] and
  /// moves from the held view's center to the frame's; its corners go from a
  /// capsule's to the menu's.
  MenuBlob _attachedBlobFor(
    _MenuFrame of,
    Rect frame, {
    required double parentScale,
    required MenuFlexShape flex,
  }) {
    final p = _progress.valueAt(of.time);
    final from = MenuAttachment.originSize(_source.shape.size, of.rect.size);
    final to = flexedRect(frame, flex);
    const small = MenuAttachment.originScale;
    final scale = math.max<double>(0, small + (1 - small) * p);
    final local = Size.lerp(from, to.size, p)!;
    final rect = Rect.fromCenter(
      center: Offset.lerp(_source.shape.center, to.center, p)!,
      width: math.max(0, local.width) * scale,
      height: math.max(0, local.height) * scale,
    );
    final fromRadius = from.shortestSide / 2;
    final toRadius =
        math.min(_tuning.cornerRadius, frame.height / 2) * parentScale;
    final radius = fromRadius + (toRadius - fromRadius) * p.clamp(0.0, 1.0);
    return MenuBlob(
      rect: rect,
      radius: math.max(0, math.min(radius * scale, rect.shortestSide / 2)),
      scale: scale,
      localSize: local,
    );
  }

  MenuStretch? _stretchOf(_MenuFrame frame) {
    final flex = frame.flex;
    if (flex.shift == Offset.zero && flex.width == 0 && flex.height == 0) {
      return null;
    }
    final from = frame.unflexedBlob.rect;
    if (from.width <= 0 || from.height <= 0) return null;
    return (from: from, to: frame.menuBlob.rect);
  }

  MenuStretch? _cardStretchOf(_MenuFrame frame) {
    final top = topCard;
    if (top == 0) return null;
    return flexStretch(
      _stack.frame(_stack.all[top - 1], frame.rect),
      _stack.flex(top, frame.rect, frame.time),
    );
  }

  /// The flex of the open menu under a finger at the time of [frame]: the
  /// shift of its center and the growth of its width and height.
  ///
  /// The menu takes the scales and drifts of [MenuFlex.valuesAt]: its width
  /// and height scale about the center across and about the edge facing
  /// the button along the vertical, which the vertical drift moves.
  MenuFlexShape _flexOfFrame(_MenuFrame frame) =>
      menuFlexOf(_flex.valuesAt(frame.time), frame.rect, _side);

  MenuBlob _rootBlobOf(_MenuFrame frame) {
    if (_stack.isEmpty) return frame.menuBlob;
    final rect = frame.rect;
    final parentScale = _stack.scaleUnder(0, frame.time);
    final root = Rect.fromLTWH(
      rect.left + rect.width * (1 - parentScale) / 2,
      rect.top,
      rect.width * parentScale,
      _rootHeight.valueAt(frame.time) * parentScale,
    );
    return _blobFor(frame, root, flex: frame.flex, parentScale: parentScale);
  }

  MenuBlob _buttonBlobOf(_MenuFrame frame) {
    if (_fading) {
      final shape = _source.shape;
      return MenuBlob(
        rect: shape,
        radius: math.min(
          shape.shortestSide / 2,
          _source.radius ?? double.infinity,
        ),
        scale: 1,
        localSize: shape.size,
      );
    }
    final p = _progress.valueAt(frame.time);
    final from = _sourceScaleAt(frame.time);
    final scale = from + (_tuning.sourceEndScale - from) * p;
    final start = _source.shape.center;
    final grows = _source.origin;
    final end = grows + (frame.rect.center - grows) * _tuning.sourceTravel;
    final center =
        start + (end - start) * p + Offset(0, _side * frame.buttonKick);
    final size = _source.shape.size * scale;
    final endWidth =
        (_source is MenuCapsuleSource
            ? _source.shape.height
            : _source.shape.width) *
        _tuning.sourceEndScale;
    final startWidth = _source.shape.width * from;
    return MenuBlob(
      rect: Rect.fromCenter(
        center: center,
        width: startWidth + (endWidth - startWidth) * p,
        height: size.height,
      ),
      radius: math.min(
        math.min(size.width, size.height) / 2,
        (_source.radius ?? double.infinity) * scale,
      ),
      scale: scale,
      localSize: _source.shape.size,
    );
  }
}
