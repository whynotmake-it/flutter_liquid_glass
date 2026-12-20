part of 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';

/// The morph between the source and the menu: where the menu lands, the
/// radius and scale it morphs through, and the fused silhouette it
/// prefetches.
extension _MenuMorph on MenuMotion {
  /// Hands the coming frames' fusions to [MenuFusion.prefetch], once per
  /// time the motion advances to: the shapes and radius at the next
  /// [MenuFusion.prefetchFrames] frames' times as the motion stands, the
  /// kicks integrated up to each. A fusion that comes back after the next
  /// frame started still serves the frame after it. The fusions carry the
  /// field once a renderer has read one ([MenuFusion.shades]), and are the
  /// edge alone before.
  ///
  /// The coming frames are the nodes of the source clock's frame grid
  /// after the motion's time (the [clock]'s frame time plus multiples of
  /// its frame period), so a frame on the grid asks for exactly the time
  /// it was fused for, and an advance to an event's time between frames
  /// still predicts the frames. Nothing is fused ahead before the
  /// clock has seen steady frames.
  void _prefetchSilhouette() {
    if (!MenuFusion.prefetches) return;
    final period = clock.framePeriod;
    final t = now;
    if (period == null || t == _prefetchedFrom) return;
    _prefetchedFrom = t;
    final frameTime = clock.frameTime;
    var ahead = frameTime + period * ((t - frameTime) / period + 1).floor();
    if (ahead <= t) ahead += period;
    for (var frame = 0; frame < MenuFusion.prefetchFrames; frame++) {
      _prefetchAt(ahead + period * frame);
    }
  }

  void _prefetchAt(double ahead) {
    final radius = _fusions.radiusAt(ahead);
    if (radius < MenuFusion.minimumRadius) return;
    final frame = _MenuFrame(this, ahead, kicks: _kicks.valuesAt(ahead));
    _fusion.prefetch(
      frame.rootBlob.rrect,
      _buttonBlobOf(frame).rrect,
      radius,
    );
  }

  // A close that starts near the source kicks it away first, so the source
  // being near says nothing until the kick has come and gone.
  bool _sourceReturned(double t) {
    if (!drawsSource ||
        _stack.isNotEmpty ||
        t - _closeStart < _tuning.sourceReturnAfter) {
      return false;
    }
    final rest = _source.shape;
    final shape = buttonBlob.rect;
    final tolerance = _tuning.sourceReturnTolerance;
    final bounds = rest.inflate(tolerance);
    final menu = menuBlob.rect;
    return (shape.left - rest.left).abs() <= tolerance &&
        (shape.top - rest.top).abs() <= tolerance &&
        (shape.right - rest.right).abs() <= tolerance &&
        (shape.bottom - rest.bottom).abs() <= tolerance &&
        bounds.contains(menu.topLeft) &&
        bounds.contains(menu.bottomRight);
  }

  bool _fusionAtRest(double t) {
    if (!_fusions.endedAt(t)) return false;
    _fusion.settle();
    return true;
  }

  // Under Reduce Motion a bar's menu stands on the capsule's own edges: the
  // iOS 27.2 simulator's [136, 62, 250, 188] under a capsule ending at 386.
  double _capsuleLanding(MenuCapsuleSource capsule) {
    if (_reduced) return 0;
    if (_pointer?.openedByHold ?? false) return _tuning.capsuleHoldLanding;
    return capsule.alone
        ? _tuning.capsuleAloneLanding
        : _tuning.capsuleSharedLanding;
  }

  void _place(double sourceScale) {
    _sourceScale = sourceScale;
    final pressed = switch (_source) {
      final MenuCapsuleSource capsule => Rect.fromCenter(
        center: _source.shape.center,
        width: _source.shape.width + 2 * _capsuleLanding(capsule),
        height: _source.shape.height,
      ),
      _ => Rect.fromCenter(
        center: _source.shape.center,
        width: _source.shape.width * sourceScale,
        height: _source.shape.height * sourceScale,
      ),
    };
    final height = _visibleRoot(_root);
    final size = Size(menuWidth, height);
    final attachment = _attachment;
    final placed = attachment != null
        ? MenuMotion.placeAttached(
            attachment: attachment,
            size: size,
            bounds: _bounds,
            padding: _padding,
            edgeMargin: _tuning.edgeMargin,
          )
        : MenuMotion.place(
            button: pressed,
            size: size,
            bounds: _bounds,
            padding: _padding,
            edgeMargin: _tuning.edgeMargin,
          );
    _shift = placed.shift;
    _left = placed.rect.left;
    _down = placed.down;
    _anchor = _down ? placed.rect.top : placed.rect.bottom;
    final reversed = !_down;
    if (reversed != _reversed) {
      _reversed = reversed;
      _root = _build(reversed: reversed);
    }
    _rootHeight.snap(now, height);
    _kicks.size(size.height);
    _frameMemo = null;
  }

  double _sourceScaleAt(double t) {
    if (_phase != _Phase.closing) return _sourceScale;
    final live = _press.scaleAt(t);
    final decay = math.exp(-(t - _closeStart) / _tuning.sourceRelax);
    return live + (_closeSource - _closeLive) * decay;
  }

  double _openingRadius(double t) {
    final target = math.min(_tuning.cornerRadius, _frameAt(t).height / 2);
    return _radiusFrom + (target - _radiusFrom) * _radius.valueAt(t);
  }

  double _closingRadius(double p) {
    final half = menuWidth / 2;
    if (_closeProgress.abs() < 1e-3) return half;
    return half + (_closeRadius - half) * p / _closeProgress;
  }

  double _localRadius(double p, double localHeight, double height, double t) {
    final raw = _phase == _Phase.closing
        ? _closingRadius(p)
        : _openingRadius(t);
    final capped = math.min(
      raw,
      math.min(menuWidth / 2, localHeight / 2),
    );
    return math.max(0, capped);
  }
}
