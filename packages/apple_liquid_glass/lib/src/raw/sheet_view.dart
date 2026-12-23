part of 'sheet.dart';

/// Lays what it holds in the part of the view left of a band that splits the
/// view from top to bottom, as [RawGlassSheet] lays its sheet: the glass
/// sheet's route lays its own wrappers there too, so what they read is the
/// media the sheet stands in. Laid twice, it changes nothing the second time:
/// the part it gives holds no band.
///
/// UIKit's page sheet on the iPhone Duo half open floats at
/// [8, 8, 459.5, 661], 8 short of the crease, in either reading direction
/// (fold passport). A band across the view, in the laptop posture, leaves
/// the sheet across it.
@internal
class const GlassSheetBand({required final Widget child, super.key})
    extends StatelessWidget {
  /// Lays [child] left of the band.
  this;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final band = media.verticalBand;
    if (band == null) return child;
    final width = band.center.dx;
    final inner = width - band.left;
    final part = Offset.zero & Size(width, media.size.height);
    return Padding(
      padding: EdgeInsets.only(right: media.size.width - width),
      child: MediaQuery(
        data: media.copyWith(
          size: part.size,
          padding: media.padding.copyWith(right: inner),
          viewPadding: media.viewPadding.copyWith(right: inner),
          viewInsets: media.viewInsets.copyWith(right: 0),
          displayFeatures: [
            for (final feature in media.displayFeatures)
              if (feature.bounds != band && feature.bounds.overlaps(part))
                feature,
          ],
        ),
        child: child,
      ),
    );
  }
}

class const _SheetView({required final RawGlassSheet sheet})
    extends StatefulWidget {
  @override
  State<_SheetView> createState() => _SheetViewState();
}

class _SheetViewState()
    extends State<_SheetView>
    with RestorationMixin<_SheetView>, _RestoresDetent<_SheetView>
    implements GlassSheet {
  // Everything _publish reads, so a frame that moved the sheet publishes it
  // and one that did not costs nothing.
  late final MotionSelection<Object?> _frames = widget.sheet.motion.select((m) {
    final layout = m.lastLayout;
    if (layout == null) return null;
    return (
      m.height,
      m.visibleRect(layout.size.height),
      m.zoom,
      m.liquid?.rounding,
      m.bottomRadius,
      m.fill,
      m.hasEvents,
    );
  });
  late final _scroll = ScrollHandoffController(_SheetHandoff(this));
  // The sheet's container, whose place on the screen a source the sheet
  // zooms out of is placed against.
  final _container = GlobalKey();
  // The source's look while the sheet zooms, stretched over the container:
  // its size and how opaque it is, and the container in the sheet's
  // coordinates.
  late final MotionSelection<_LookPose?> _look = widget.sheet.motion.select((
    m,
  ) {
    final zoom = m.zoom;
    final zoomed = _zoomed(m, Radius.zero, Radius.zero);
    if (zoom == null || zoomed == null) return null;
    return (size: zoom.source, over: zoomed.body.size, opacity: zoom.look);
  });
  // What is shown from inside the sheet stands on.
  late final _SheetStack _stack = _SheetStack(this);
  // What the sheet was built with first, which it lets go of as it goes
  // whatever a later build gives.
  late final GlassSheetController? _controller = _spec.controller;
  late final GlassStackHost? _stackedOn = _spec.stackedOn;
  late final GlassSheetStackHost? _stackHost = _spec.stackHost;
  final _frame = ValueNotifier(
    _Frame(
      height: 0,
      transform: Matrix4.identity(),
      body: RSuperellipse.zero,
    ),
  );
  final ValueNotifier<double> _fill = ValueNotifier<double>(0);
  // What the content sits on: the glass share, 1 - [_fill].
  final ValueNotifier<double> _glassShare = ValueNotifier<double>(1);
  // How far the sheet has become a capsule, which a page in it reads.
  late final _SheetCapsule _capsule = _SheetCapsule(widget.sheet.motion);
  // Whether the sheet grows out of a glass source or back into it, its glass
  // and the source's fused on the container (SheetMotionLiquid.liquid).
  late final MotionSelection<bool> _liquid = widget.sheet.motion.select(
    (m) => m.liquid != null,
  );
  // Whether that fused glass draws: not where the sheet's docked fill, whole,
  // covers it.
  late final MotionSelection<bool> _fusedGlass = widget.sheet.motion.select(
    (m) => m.liquid != null && m.fill < 1,
  );
  // Whether the sheet draws its own background: in a liquid zoom only its
  // docked fill, over the fused glass ([_glassFrame]).
  late final MotionSelection<bool> _ownBackground = widget.sheet.motion.select(
    (m) => m.liquid == null || m.fill > 0,
  );
  // How far the sheet's content shows through a liquid zoom.
  late final MotionSelection<double> _shown = widget.sheet.motion.select(
    (m) => 1 - (m.liquid?.look ?? 0),
  );
  // The fused glass of a liquid zoom, in the container's coordinates: the
  // sheet's corners of the moment, the source's glass, and the source's
  // tint as long as its look shows.
  late final MotionSelection<GlassFrame> _liquidFrame = widget.sheet.motion
      .select((m) {
        final liquid = m.liquid;
        if (liquid == null) return const GlassFrame();
        final tint = liquid.glass.tint;
        return GlassFrame(
          outline: _fusedOutline(m),
          tint: tint?.withValues(alpha: tint.a * liquid.look),
        );
      });
  GlassOutline? _fusedOutline(SheetMotion motion) => motion.liquid?.outline(
    motion.topRadiusFor(_topRadius),
    motion.bottomRadius,
  );
  // The glass's outline: the top corners' radius and the bottom corners'
  // of the moment, one shape, so its rim runs round the bottom corners. It
  // hides while a liquid zoom draws the glass ([_liquidFrame]).
  late final MotionSelection<GlassFrame> _glassFrame = widget.sheet.motion
      .select((m) {
        if (!m.isLaidOut) {
          return GlassFrame(
            shape: LiquidRoundedSuperellipse.vertical(
              top: _topRadius,
              bottom: _topRadius,
            ),
          );
        }
        final top = Radius.circular(m.topRadiusFor(_topRadius));
        final bottom = Radius.circular(m.bottomRadius);
        final zoomed = _zoomed(m, top, bottom);
        return GlassFrame(
          shape: LiquidRoundedSuperellipse.vertical(
            top: (zoomed?.top ?? top).x,
            bottom: (zoomed?.bottom ?? bottom).x,
          ),
          rect: zoomed?.body,
          opacity: m.liquid == null ? 1 : 0,
        );
      });

  // A sheet zooming out of its source or back into it, in its own
  // coordinates: laid out at its size, it is drawn scaled to cover the
  // container from its top leading corner, so the container never shows
  // past the sheet; its body is the container, and its corners are on
  // their way from the source's to its own.
  ({double scale, Rect body, Radius top, Radius bottom})? _zoomed(
    SheetMotion motion,
    Radius top,
    Radius bottom,
  ) {
    final zoom = motion.zoom;
    final width = motion.lastLayout?.size.width ?? 0;
    final height = motion.height;
    if (zoom == null || width <= 0 || height <= 0) return null;
    final rect = zoom.rect;
    final scale = math.max(rect.width / width, rect.height / height);
    if (scale <= 0) return null;
    final body = Rect.fromLTWH(0, 0, rect.width / scale, rect.height / scale);
    if (motion.liquid case final liquid?) {
      return (
        scale: scale,
        body: body,
        top: Radius.circular(liquid.radiusFor(top.x) / scale),
        bottom: Radius.circular(liquid.radiusFor(bottom.x) / scale),
      );
    }
    final from = Radius.circular(zoom.sourceRadius / scale);
    return (
      scale: scale,
      body: body,
      top: Radius.lerp(from, top, zoom.reach)!,
      bottom: Radius.lerp(from, bottom, zoom.reach)!,
    );
  }

  // The detent the sheet rests at or heads to, as an index of its detents.
  @override
  final _DetentIndex _detent = _DetentIndex();
  // The route's detents until the app sets others.
  late List<GlassSheetDetent> _detents = _spec.detents;
  late GlassSheetDetent? _largestUndimmed = _spec.largestUndimmedDetent;
  // The app's detent while its resolver makes it inactive: the sheet rests
  // at the active detent nearest its height meanwhile, and returns to it.
  GlassSheetDetent? _wanted;
  GlassSizeClass _horizontalSizeClass = GlassSizeClass.compact;
  GlassSizeClass _verticalSizeClass = GlassSizeClass.regular;
  // The layout the law last took, which orders the detents the drag handle
  // steps through.
  final _laidOut = ValueNotifier<SheetLayout?>(null);
  late final _range = _DetentRange(this);
  late final List<Interaction> _detentInput = [
    CommandInteraction(onAdjust: (input) => _step(input.time, input.command)),
  ];
  // NEAR: over a control or a list that wants the touch too, the drag
  // starts past the gesture arena's 18 point slop, where UIKit's pan,
  // begun after another gesture failed, starts from where it began.
  late final _drag = DragInteraction(
    axis: Axis.vertical,
    contendsWithControls: true,
    global: true,
    onStart: _dragStart,
    onUpdate: _dragUpdate,
    // A finger that held still before it lifted releases at the speed of
    // its last moves, as UIKit's sheet pan reads it.
    onEnd: (details) =>
        _release(_SheetPull.sheet, details.time, details.velocity.dy),
    onCancel: (_) {
      if (_pulledBy(_SheetPull.sheet)) _motion?.dragCancel(_frameTime);
    },
  );
  late final List<Interaction> _interactions = [_SheetTouch(this), _drag];
  EdgeInsets _padding = EdgeInsets.zero;
  bool _insetBothSides = false;
  double _topOffset = SheetLayout.phoneTopOffset;
  bool _banded = false;
  SheetStance _stance = const EdgeAttachedSheetStance();
  bool get _fullScreen => _stance is FullScreenSheetStance;
  // Where the sheet stands clear of the window's edges, in the window, or
  // null where it hangs from the bottom edge across the window.
  Rect? get _detached => switch (_stance) {
    FloatingSheetStance(:final frame) || FormSheetStance(:final frame) => frame,
    EdgeAttachedSheetStance() || FullScreenSheetStance() => null,
  };
  // The keyboard the sheet lays out over: where the guide sends it, the
  // keyboard's rest while UIKit announces it moving.
  late final GlassKeyboardGuide _guide = GlassKeyboardGuide(
    clock: widget.sheet.motion.clock,
  );
  double _keyboard = 0;
  // The keyboard in this frame, which the content's insets read.
  double _liveKeyboard = 0;
  double _restKeyboard = 0;
  double _keyboardCover = 0;
  // This sheet as the presentation it stacks on reads it.
  late final _SheetPresence _presence = _SheetPresence(this);
  double _coverOpacity = 0;
  // What is stacked on the presentation stacked on this one adds to this
  // one's cover, all the way in.
  double _deepCover = 0;
  double? _fitted;
  double _dragY = 0;
  // Which drag moves the sheet while its motion drags: a second finger's
  // waits until the first one's ends.
  _SheetPull _pull = _SheetPull.sheet;
  // The stamp of the latest event of a touch on the sheet, which a drag
  // the content's scrollable hands on happens at.
  double _stamp = 0;
  int? _touch;
  bool _touchDragged = false;
  Offset _touchFrom = Offset.zero;
  // Where the touch went down on the screen: a finger that travels past
  // the drag slop from it is no tap, whatever drags with it, the sheet's
  // own drag or a scroll view that hands its drags to the sheet.
  Offset _touchAt = Offset.zero;
  // Whether the touch landed on a control of the content, a bar button
  // say, whose tap is its own and no tap on the drag handle band.
  bool _touchOnControl = false;
  final _dragHandleRegion = GlobalKey();
  // The page's touches above the sheet, which pick the sheet up as they
  // cross its top edge.
  InputCapture? _exterior;
  final _body = GlobalKey();

  @override
  RawGlassSheet get _spec => widget.sheet;

  SheetMotion? get _motion =>
      widget.sheet.motion.isLaidOut ? widget.sheet.motion : null;

  // The top corners' radius: the sheet's cornerRadius, else UIKit's 38.
  double _topRadius = _SheetLook.topRadius;

  bool get _dismissing => _spec.dismissing.value;

  double get _now => widget.sheet.motion.clock.now;

  // The time a release or a cancel acts at: the frame's, not an earlier
  // stamp's.
  double get _frameTime => widget.sheet.motion.clock.frameTime;

  @override
  List<GlassSheetDetent> get detents => _detents;

  @override
  GlassSheetDetent? get largestUndimmedDetent => _largestUndimmed;

  @override
  GlassSheetDetent get detent => detents[_detent.value];

  @override
  void initState() {
    super.initState();
    assert(_spec.detents.isNotEmpty, 'a sheet rests at a detent');
    _detent.value = math.max(
      0,
      detents.indexOf(_spec.initialDetent ?? detents[0]),
    );
    _frames.addListener(_stepped);
    _controller?._attach(this);
    _stack.addListener(_publish);
    _stackHost?._sheet = this;
    _stackedOn?.stack(_presence);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _guide.read(context, jump: true);
    _place();
    final dim = GlassColors.dimmingOpacityOf(
      GlassTraits.of(context).brightness,
    );
    widget.sheet.motion.dimOpacity = dim;
    _coverOpacity = SheetLayout.stackCover * dim;
    _deepCover = (SheetLayout.deepStackCover - SheetLayout.stackCover) * dim;
    _keyboard = _guide.target;
    _liveKeyboard = GlassKeyboard.heightOf(context);
    _restKeyboard = GlassKeyboard.of(context).restHeight;
    (_exterior ??= InputCapture(
      context: context,
      interactions: [_ExteriorPan(this)],
    )).arm();
    widget.sheet.motion.displayRadius = MediaQuery.maybeDisplayCornerRadiiOf(
      context,
    )?.bottomLeft.x;
    _resolveCorners();
    _relayout(_now);
  }

  // Where the sheet stands in its window, and the room its law lays it out
  // in.
  void _place() {
    final padding = MediaQuery.paddingOf(context);
    final window = MediaQuery.sizeOf(context);
    _insetBothSides = padding.left > 0 && padding.right > 0;
    _stance = _stanceAt(
      context,
      sizing: _spec.sizing,
      placement: _spec.placement,
      detented: _detents.any((detent) => !detent.isLarge),
      keyboard: _guide.target,
      formSize: _spec.formSize,
    );
    final detached = _detached;
    final environment = GlassEnvironment.of(context);
    _horizontalSizeClass = environment.horizontalSizeClass;
    _verticalSizeClass = environment.verticalSizeClass;
    _topOffset = SheetLayout.topOffsetFor(
      phone: environment.formFactor == GlassFormFactor.phone,
      homeIndicator: MediaQuery.viewPaddingOf(context).bottom > 0,
      compactWidth: environment.horizontalSizeClass == GlassSizeClass.compact,
      compactHeight: environment.verticalSizeClass == GlassSizeClass.compact,
    );
    // Over a docked sheet, a stacked one leaves a band of it showing above.
    final band = (_stackedOn?.dock ?? 0) >= 1 ? _topOffset : 0.0;
    _banded = band > 0;
    _padding = detached != null
        ? EdgeInsets.only(
            top: detached.top,
            bottom: window.height - detached.bottom,
          )
        : EdgeInsets.only(
            top: _fullScreen ? 0 : padding.top + band,
            bottom: padding.bottom,
          );
  }

  void _resolveCorners() {
    final cornerRadius = _spec.cornerRadius;
    _topRadius =
        cornerRadius ??
        (_detached != null ? SheetLayout.detachedRadius : _SheetLook.topRadius);
    widget.sheet.motion.preferredRadius = cornerRadius;
  }

  @override
  void didUpdateWidget(_SheetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(
      identical(oldWidget.sheet.motion, widget.sheet.motion),
      'a sheet keeps its law',
    );
    final old = oldWidget.sheet;
    if (old.cornerRadius != _spec.cornerRadius ||
        old.formSize != _spec.formSize ||
        old.sizing != _spec.sizing ||
        old.placement != _spec.placement) {
      _place();
      _resolveCorners();
      _relayout(_now);
    }
  }

  @override
  void dispose() {
    _stackedOn?.unstack(_presence);
    _stack
      ..removeListener(_publish)
      ..dispose();
    final host = _stackHost;
    if (identical(host?._sheet, this)) host?._sheet = null;
    _guide.dispose();
    _controller?._detach(this);
    _exterior?.dispose();
    _frames.removeListener(_stepped);
    _laidOut.dispose();
    _scroll.dispose();
    _frame.dispose();
    _fill.dispose();
    _glassShare.dispose();
    _detent.dispose();
    super.dispose();
  }

  void _stepped() {
    _deliver();
    _publish();
    if (_stance is FormSheetStance &&
        _coverOf(widget.sheet.motion) != _keyboardCover) {
      setState(() {});
    }
  }

  // How much of the content, in its own points, the keyboard covers. A
  // card's frame springs on its own when the keyboard is announced, ahead
  // of or behind the keyboard, so its content measures the keyboard
  // against the frame drawn in this frame, not the rest the frame heads to.
  double _coverOf(SheetMotion motion) {
    final layout = motion.lastLayout;
    if (_stance is! FormSheetStance || layout == null) {
      return motion.keyboardOver(_liveKeyboard);
    }
    final drawn = motion.visibleRect(layout.size.height);
    if (drawn.height <= 0) return 0;
    final over = drawn.bottom - (layout.size.height - _liveKeyboard);
    return over.clamp(0.0, drawn.height) * motion.height / drawn.height;
  }

  @override
  void animateTo(GlassSheetDetent detent) {
    final i = detents.indexOf(detent);
    final motion = _motion;
    if (i < 0 || motion == null || _dismissing) return;
    final at = motion.indexOfDetent(i);
    if (at < 0) return;
    _wanted = null;
    motion.animateTo(_now, at);
    _deliver();
  }

  @override
  void setDetents(
    List<GlassSheetDetent> detents, {
    GlassSheetDetent? selected,
    GlassSheetDetent? largestUndimmedDetent,
  }) {
    assert(detents.isNotEmpty, 'a sheet rests at a detent');
    if (_dismissing) return;
    final current = _wanted ?? detent;
    var keep = detents.indexOf(current);
    if (keep < 0 && selected != null) keep = detents.indexOf(selected);
    if (keep < 0) keep = _nearestIn(detents);
    bool fitted(List<GlassSheetDetent> list) => list.any((d) => d.isFitted);
    bool detented(List<GlassSheetDetent> list) => list.any((d) => !d.isLarge);
    final refit = fitted(detents) != fitted(_detents);
    final replace = detented(detents) != detented(_detents);
    _detents = List.unmodifiable(detents);
    _largestUndimmed = largestUndimmedDetent;
    _wanted = null;
    if (refit) {
      _content = null;
      _fitted = null;
    }
    if (replace) {
      _place();
      _resolveCorners();
    }
    _detent.point(keep, changed: detents[keep] != current);
    _keepDetent();
    setState(() {});
    _relayout(_now);
  }

  // The position in [detents] of the detent nearest the height the sheet
  // rests at or heads to; the first before the sheet's first layout.
  int _nearestIn(List<GlassSheetDetent> detents) {
    final size = widget.sheet.motion.lastLayout?.size;
    if (size == null) return 0;
    final resolved = _layoutOf(
      size,
      detents: detents,
      selected: detents.first,
    ).resolve();
    return _nearestOf(resolved.heights, resolved.order);
  }

  // Of the detents at [order] with [heights], the position of the one
  // nearest the height the sheet heads to, the lowest before its first
  // layout.
  int _nearestOf(List<double> heights, List<int> order) {
    final motion = widget.sheet.motion;
    final from = motion.isLaidOut ? motion.heights[motion.index] : 0.0;
    var best = 0;
    for (var i = 1; i < heights.length; i++) {
      if ((heights[i] - from).abs() < (heights[best] - from).abs()) best = i;
    }
    return order[best];
  }

  @override
  void invalidateDetents() {
    if (_dismissing) return;
    if (_layout(_now, widget.sheet.motion.lastLayout?.size, resolve: true)) {
      _publish();
    }
  }

  void _deliver() {
    final motion = _motion;
    if (motion == null) return;
    for (final event in motion.drainEvents()) {
      if (!mounted) return;
      switch (event) {
        case SheetDetentChanged(:final index, :final byUser):
          _detent.value = motion.detentAt(index);
          // UIKit reports a detent the user picks, not one set from code.
          if (byUser) {
            _wanted = null;
            _spec.onDetentChanged?.call(detent);
          }
        case SheetDismissed() || SheetDismissRefused():
          if (!_dismissing) _spec.onDismiss();
      }
    }
  }

  bool get _dismissAllowed => _spec.canDismiss();

  // The container's size reaches the law in the frame's resolve phase, so
  // the sheet's first frame draws it where it starts.
  void _sized(double t, Size size) {
    if (!mounted) return;
    final box = _container.currentContext?.findRenderObject();
    if (box is RenderBox && box.attached) {
      widget.sheet.motion.origin = box.localToGlobal(Offset.zero);
    }
    _layout(t, size);
    _publish();
  }

  // Unlike the container's, the content's size moves the sheet a frame
  // later, as its spring publishes.
  void _fittedHeight(double t, Size size) {
    if (!mounted || _fitted == size.height) return;
    _fitted = size.height;
    _layout(t, widget.sheet.motion.lastLayout?.size);
  }

  void _relayout(double t) {
    if (_layout(t, widget.sheet.motion.lastLayout?.size)) _publish();
  }

  SheetLayout _layoutOf(
    Size size, {
    required List<GlassSheetDetent> detents,
    required GlassSheetDetent selected,
    GlassSheetDetent? largestUndimmed,
  }) => SheetLayout(
    size: size,
    padding: _padding,
    keyboard: _keyboard,
    fittedHeight: _fitted,
    detents: detents,
    selected: selected,
    largestUndimmed: largestUndimmed,
    stance: _stance,
    topOffset: _topOffset,
    horizontalSizeClass: _horizontalSizeClass,
    verticalSizeClass: _verticalSizeClass,
  );

  bool _layout(double t, Size? size, {bool resolve = false}) {
    if (size == null) return false;
    final motion = widget.sheet.motion;
    // A form sheet's card has the one detent, its frame.
    if (_stance is FormSheetStance) {
      motion.layout(
        t,
        resolve: resolve,
        keyboardSprings: _guide.springs,
        _layoutOf(
          size,
          detents: const [GlassSheetDetent.large],
          selected: GlassSheetDetent.large,
        ),
      );
      _laidOut.value = motion.lastLayout;
      return true;
    }
    var layout = _layoutOf(
      size,
      detents: detents,
      selected: _wanted ?? detent,
      largestUndimmed: _largestUndimmed,
    );
    // The law resolves the detents again only on a new layout or when asked
    // to, and so does the sheet: a resolver that changed its answer waits
    // for invalidateDetents.
    final last = motion.lastLayout;
    if (!resolve &&
        last != null &&
        layout.copyWith(selected: last.selected) == last) {
      return true;
    }
    final resolved = layout.resolve();
    if (!resolved.active) {
      if (kDebugMode) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: FlutterError(
              'Every detent of a glass sheet is inactive.\n'
              'A custom detent whose resolver answers null is inactive, and '
              'a sheet rests at an active one; the sheet keeps the heights '
              'it resolved last.',
            ),
            library: 'apple_liquid_glass',
          ),
        );
      }
      if (motion.isLaidOut) return false;
    }
    final shown = _shownOf(resolved.heights, resolved.order);
    layout = layout.copyWith(selected: detents[shown]);
    motion.layout(t, layout, resolve: resolve, keyboardSprings: _guide.springs);
    _laidOut.value = motion.lastLayout;
    // The law keeps its place among the heights, not its detent, when the
    // detents change or one turns inactive or active.
    final raised = layout.keyboardOverSheet > 0 && !layout.fullScreen;
    if (!raised && !motion.isDragging && !motion.isDismissing) {
      final at = motion.indexOfDetent(shown);
      if (at != motion.index) {
        motion.animateTo(t, at);
      } else if (_detent.value != shown) {
        motion.clock.schedulePublish(() {
          if (mounted) _detent.value = shown;
        });
      }
    }
    return true;
  }

  // The position in [detents] the sheet shows: the app's detent where it is
  // active, else the active one nearest the height the sheet heads to.
  int _shownOf(List<double> heights, List<int> order) {
    final wanted = _wanted ?? detent;
    final at = detents.indexOf(wanted);
    if (order.contains(at)) {
      _wanted = null;
      return at;
    }
    _wanted = wanted;
    return _nearestOf(heights, order);
  }

  void _publish() {
    final motion = _motion;
    if (motion == null) return;
    final size = motion.lastLayout!.size;
    final h = motion.height;
    final drawn = motion.visibleRect(size.height);
    var bottom = Radius.circular(motion.bottomRadius);
    var top = Radius.circular(motion.topRadiusFor(_topRadius));
    var body = Size(size.width, h);
    final zoomed = _zoomed(motion, top, bottom);
    if (zoomed != null) {
      body = zoomed.body.size;
      top = zoomed.top;
      bottom = zoomed.bottom;
    }
    final k =
        zoomed?.scale ?? (size.width <= 0 ? 1.0 : drawn.width / size.width);
    final ky = zoomed == null && motion.stretch != 1 && h > 0
        ? drawn.height / h
        : k;
    final transform = Matrix4.translationValues(drawn.left, drawn.top, 0);
    transform.multiply(Matrix4.diagonal3Values(k, ky, 1));
    final stacked = _stack._top;
    var hidden = false;
    var cover = 0.0;
    if (stacked != null) {
      cover =
          stacked.dimming *
          (_coverOpacity + _deepCover * stacked.stackedDimming);
      if (motion.dock > 0) {
        // A sheet stacked on this one presses it back as it comes in at
        // its largest, not while it floats over it: the top corners round
        // to the display's.
        final depth = stacked.entry * stacked.dock;
        top = Radius.lerp(top, Radius.circular(motion.dockedRadius), depth)!;
        if (!motion.traits.reduceMotion) {
          final recede = SheetLayout.recede(
            depth: depth,
            recede: stacked.recede,
            width: size.width,
            top: drawn.top,
            fullTop: _padding.top,
            topOffset: _topOffset,
            banded: _banded,
            insetBothSides: _insetBothSides,
          );
          transform.setFrom(
            Matrix4.translationValues(recede.shift.dx, recede.shift.dy, 0)
              ..scaleByDouble(recede.scale, recede.scale, 1, 1)
              ..multiply(transform),
          );
        }
      } else {
        hidden = stacked.presence == PresenceStatus.shown;
      }
    }
    _frame.value = _Frame(
      hidden: hidden,
      cover: cover,
      height: h,
      transform: transform,
      body: RSuperellipse.fromLTRBAndCorners(
        0,
        0,
        body.width,
        body.height,
        topLeft: top,
        topRight: top,
        bottomLeft: bottom,
        bottomRight: bottom,
      ),
      glassEdge: _fusedOutline(motion)?.path,
    );
    _fill.value = motion.fill;
    _glassShare.value = 1 - motion.fill;
  }

  void _down(PointerDownInput input) {
    _stamp = input.time;
    final motion = _motion;
    if (motion == null || _dismissing || _touch != null) return;
    _touch = input.pointer;
    _touchDragged = false;
    _touchFrom = input.position;
    _touchAt = input.globalPosition;
    _touchOnControl = _controlAt(input.globalPosition);
    motion.press(_stamp);
  }

  void _move(PointerMoveInput input) {
    _stamp = input.time;
    if (input.pointer == _touch &&
        (input.globalPosition - _touchAt).distance > _drag.slop) {
      _touchDragged = true;
    }
  }

  void _up(int pointer, double t, {required bool lifted}) {
    _stamp = t;
    if (pointer != _touch) return;
    _touch = null;
    final motion = _motion;
    if (motion == null) return;
    if (!motion.isDragging) motion.unpress(_stamp);
    if (lifted &&
        !_touchDragged &&
        !_touchOnControl &&
        _touchFrom.dy < SheetMotion.dragHandleHitHeight) {
      motion.tapDragHandle(_stamp);
    }
    _deliver();
  }

  // Whether a region that acts lies under [global] in the sheet, other than
  // the drag handle's own.
  bool _controlAt(Offset global) {
    final result = HitTestResult();
    RendererBinding.instance.hitTestInView(
      result,
      global,
      View.of(context).viewId,
    );
    final handle = _dragHandleRegion.currentContext?.findRenderObject();
    return result.path.any(
      (entry) =>
          !identical(entry.target, handle) && InputRegion.actsAt(entry.target),
    );
  }

  // The sheet's top on the screen as drawn, or null before its first
  // layout.
  double? get _drawnTop {
    final box = _body.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero).dy;
  }

  // Whether a touch at [global] lands on the page above a sheet that leaves
  // the page live: undimmed, floating, at rest under no other finger.
  bool _exteriorAbove(Offset global) {
    final motion = _motion;
    if (motion == null || _dismissing || _fullScreen || _detached != null) {
      return false;
    }
    if (_touch != null || motion.isDragging) return false;
    if (motion.dimming > 0 || motion.dock >= 1) return false;
    final top = _drawnTop;
    return top != null && global.dy < top;
  }

  // Picks the sheet up at its [top] edge, which the finger at [y] has just
  // crossed: the top goes to the finger at once.
  bool _exteriorPick(double t, double top, double y) {
    final motion = _motion;
    if (motion == null || _dismissing || _touch != null || motion.isDragging) {
      return false;
    }
    motion.dismissible = _dismissAllowed;
    _pull = _SheetPull.sheet;
    motion.dragStart(t, top);
    motion.dragUpdate(t, y);
    _deliver();
    return true;
  }

  void _exteriorMove(double t, double y) {
    final motion = _motion;
    if (motion == null || !motion.isDragging) return;
    motion.dragUpdate(t, y);
  }

  // Whether the finger that drags the sheet waits for another one's pull to
  // end.
  bool _dragWaits = false;

  void _dragStart(DragInteractionDetails details) {
    _touchDragged = true;
    _dragWaits = _motion?.isDragging ?? false;
    // The translation has the slop taken out, so the sheet catches up to
    // the finger less the slop at once, as UIKit's pan does when it begins.
    if (!_dragWaits) _pullSheet(details, from: 0);
  }

  void _pullSheet(DragInteractionDetails details, {required double from}) {
    final motion = _motion;
    if (motion == null || _dismissing) return;
    motion.dismissible = _dismissAllowed;
    _pull = _SheetPull.sheet;
    motion.dragStart(details.time, from, at: _grip(motion));
    motion.dragUpdate(details.time, details.translation.dy);
  }

  // Where the touch holds the sheet, in its container's coordinates.
  Offset? _grip(SheetMotion motion) =>
      _touch == null ? null : _touchAt - motion.origin;

  bool _pulledBy(_SheetPull pull) =>
      _pull == pull && (_motion?.isDragging ?? false);

  void _dragUpdate(DragInteractionDetails details) {
    if (_dragWaits && !(_motion?.isDragging ?? false)) {
      _dragWaits = false;
      _pullSheet(details, from: details.translation.dy);
      return;
    }
    if (!_pulledBy(_SheetPull.sheet)) return;
    _motion?.dragUpdate(details.time, details.translation.dy);
  }

  void _release(_SheetPull pull, double t, double velocity) {
    if (!_pulledBy(pull)) return;
    _motion?.dragEnd(math.max(t, _frameTime), velocity);
    _deliver();
  }

  void _scrollDragBy(double delta) {
    final motion = _motion;
    if (motion == null || _dismissing) return;
    final t = math.max(_stamp, _frameTime);
    if (!motion.isDragging) {
      motion.dismissible = _dismissAllowed;
      _pull = _SheetPull.content;
      _dragY = 0;
      motion.dragStart(t, 0, at: _grip(motion));
    }
    if (_pull != _SheetPull.content) return;
    _dragY += delta;
    motion.dragUpdate(t, _dragY);
  }

  bool get _canExpand {
    final motion = _motion;
    if (motion == null) return false;
    return motion.height < motion.heights.last - 0.5;
  }

  // Whether another finger drags the sheet than the one that scrolls.
  bool get _heldBeside => _pulledBy(_SheetPull.sheet);

  // The content widget is reused while its builder holds, so a rebuild of
  // the chrome (each keyboard-inset frame) leaves the builder alone. A
  // detent change hands the scope a new detent over the same content: only
  // what reads the sheet through GlassSheet.of rebuilds.
  Widget? _content;
  WidgetBuilder? _contentBuilder;

  // The background and the drag handle band's drawing likewise: the builders
  // run in elements of their own, again only when the builder, the
  // stance or, for the drag handle, the detents or whether it shows change.
  Widget? _background;
  RawGlassSheetBackgroundBuilder? _backgroundBuilder;
  SheetStance? _backgroundStance;
  Widget? _liquidBackground;
  RawGlassSheetBackgroundBuilder? _liquidBuilder;
  SheetStance? _liquidStance;
  Widget? _dragHandlePart;
  RawGlassSheetDragHandleBuilder? _dragHandleBuilder;
  List<GlassSheetDetent>? _dragHandleDetents;
  bool? _dragHandleShown;

  Widget _contentFor() {
    var content = _content;
    final builder = _spec.builder;
    if (content == null || builder != _contentBuilder) {
      _contentBuilder = builder;
      final app = PrimaryScrollController(
        controller: _scroll,
        child: Builder(builder: builder),
      );
      content = _content = detents.any((d) => d.isFitted)
          ? Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: double.infinity,
                child: MotionMeasure(onSize: _fittedHeight, child: app),
              ),
            )
          : app;
    }
    return content;
  }

  Widget _backgroundFor() {
    var background = _background;
    final builder = _spec.backgroundBuilder;
    if (background == null ||
        builder != _backgroundBuilder ||
        _stance != _backgroundStance) {
      _backgroundBuilder = builder;
      _backgroundStance = _stance;
      final details = RawGlassSheetBackgroundDetails(
        frame: _glassFrame,
        fill: _fill,
        stance: _stance,
      );
      background = _background = builder == null
          ? const SizedBox.shrink()
          : Builder(builder: (context) => builder(context, details));
    }
    return background;
  }

  // The sheet's own background, hidden while a liquid zoom of a sheet on
  // glass draws the sheet's glass fused with its source's, where it may grow
  // out of one.
  Widget _hiddenWhileLiquid(Widget child) => _spec.sourceContent == null
      ? child
      : MotionVisibility(visible: _ownBackground, child: child);

  // The sheet's content, which fades in as a liquid zoom opens, where it
  // may grow out of a source's glass.
  Widget _mayFade(Widget child) =>
      _spec.sourceContent == null ? child : _Shown(shown: _shown, child: child);

  // The sheet's background drawn in the outline of a liquid zoom, on glass,
  // for a sheet whose source may be glass of its own.
  Widget? _liquidBackgroundFor() {
    final builder = _spec.backgroundBuilder;
    if (builder == null || widget.sheet.motion.glassSource == null) {
      return _liquidBackground = null;
    }
    var background = _liquidBackground;
    if (background == null ||
        builder != _liquidBuilder ||
        _stance != _liquidStance) {
      _liquidBuilder = builder;
      _liquidStance = _stance;
      final details = RawGlassSheetBackgroundDetails(
        frame: _liquidFrame,
        fill: const _NoFill(),
        stance: _stance,
      );
      background = _liquidBackground = Builder(
        builder: (context) => builder(context, details),
      );
    }
    return background;
  }

  Widget _dragHandleFor() {
    var part = _dragHandlePart;
    final builder = _spec.dragHandleBuilder;
    final shown = _spec.showDragHandle;
    if (part == null ||
        builder != _dragHandleBuilder ||
        !identical(detents, _dragHandleDetents) ||
        shown != _dragHandleShown) {
      _dragHandleBuilder = builder;
      _dragHandleDetents = detents;
      _dragHandleShown = shown;
      part = _dragHandlePart = _SheetDragHandlePart(
        builder: builder,
        shown: shown,
        detents: detents,
      );
    }
    return part;
  }

  // A step of the keyboard or a screen reader, along the detents by
  // height.
  void _step(double t, ValueCommand command) {
    final motion = _motion;
    if (motion == null || _dismissing) return;
    final at = motion.indexOfDetent(_detent.value);
    if (at < 0) return;
    final last = motion.heights.length - 1;
    final to = switch (command) {
      .increase || .increaseLarge => at + 1,
      .decrease || .decreaseLarge => at - 1,
      .toMinimum => 0,
      .toMaximum => last,
    }.clamp(0, last);
    if (to == at) return;
    motion.pick(t, to);
    _deliver();
  }

  String _detentName(GlassLocalizations strings, int index) {
    final detent = detents[index];
    if (detent.isLarge) return strings.sheetLargeDetentValue;
    if (detent == GlassSheetDetent.medium) {
      return strings.sheetMediumDetentValue;
    }
    final motion = widget.sheet.motion;
    return strings.sheetDetentValue(
      motion.indexOfDetent(index) + 1,
      motion.heights.length,
    );
  }

  // The scale of the sheet floating on a screen of this width: the target
  // keeps its 44 points on screen at the smallest scale the sheet rests at.
  double _floatingScale(BuildContext context) => _detached != null
      ? 1
      : 1 - 2 * SheetMotion.floatingInset / MediaQuery.sizeOf(context).width;

  // The band at the top where a tap cycles the detents, as a target the
  // keyboard and screen readers step the detents with: a box from the
  // sheet's top edge at least 44 points square on screen, so the target
  // stays inside the sheet's clip. No finger reaches it: a touch there is
  // the sheet's drag and tap, and reaches the content below.
  Widget _dragHandle(BuildContext context, Widget drawn) {
    final top =
        _SheetLook.dragHandleOffset - _SheetLook.dragHandleSize.height / 2;
    final side = glassMinimumTargetExtent / _floatingScale(context);
    return Align(
      alignment: Alignment.topCenter,
      child: InputRegion(
        key: _dragHandleRegion,
        interactions: _detentInput,
        semantics: SemanticsProperties(
          label: GlassLocalizations.of(context).sheetDragHandleLabel,
        ),
        adjustRange: _range,
        child: _DetentValue(
          state: this,
          child: SizedBox(
            width: math.max(_SheetLook.dragHandleSize.width, side),
            height: math.max(top + _SheetLook.dragHandleSize.height, side),
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: top),
                child: ExcludeSemantics(child: drawn),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final content = _contentFor();
    final detached = _detached;
    final keyboard = _keyboardCover = _coverOf(widget.sheet.motion);
    final inner = _sheetMedia(
      media,
      size: switch (detached) {
        null => null,
        final frame when _stance is FormSheetStance => frame.size,
        final frame => Size(frame.width, media.size.height),
      },
      padding: detached != null
          ? EdgeInsets.zero
          : media.padding.copyWith(
              top: 0,
              bottom: math.max(
                0,
                media.bottomPaddingWithoutKeyboard - keyboard,
              ),
            ),
      viewPadding: detached != null
          ? EdgeInsets.zero
          : media.viewPadding.copyWith(top: 0),
      keyboard: keyboard,
      restKeyboard: widget.sheet.motion.keyboardOverAtRest(_restKeyboard),
      compactWidth: _stance is FormSheetStance,
      child: content,
    );
    final sheet = LayoutBuilder(
      // It only builds: fitted content lays out in the container's
      // height less the safe area, which only layout knows.
      builder: (context, constraints) => MotionMeasure(
        onSize: _sized,
        child: Stack(
          key: _container,
          children: [
            if (_liquidBackgroundFor() case final glass?)
              Positioned.fill(
                key: const ValueKey('liquid'),
                child: IgnorePointer(
                  child: MotionVisibility(visible: _fusedGlass, child: glass),
                ),
              ),
            Positioned.fill(
              key: const ValueKey('sheet'),
              child: _SheetBox(
                frame: _frame,
                // The sheet's frame is a node of its own under its route's,
                // which covers the screen: a test finds the sheet there.
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  child: InputRegion(
                    interactions: _interactions,
                    child: Stack(
                      key: _body,
                      fit: StackFit.expand,
                      children: [
                        RepaintBoundary(
                          child: _hiddenWhileLiquid(_backgroundFor()),
                        ),
                        // Fitted content lays out up to the maximum, not
                        // the sheet's height, so content that grows is
                        // measured at its new height in the frame it
                        // grows, while the sheet follows a frame later.
                        if (detents.any((d) => d.isFitted))
                          OverflowBox(
                            alignment: Alignment.topLeft,
                            minHeight: 0,
                            maxHeight: math.max(
                              0,
                              detached?.height ??
                                  constraints.maxHeight -
                                      media.padding.top -
                                      media.padding.bottom,
                            ),
                            child: _mayFade(inner),
                          )
                        else
                          _mayFade(inner),
                        if (!_fullScreen &&
                            _stance is! FormSheetStance &&
                            (_spec.showDragHandle || detents.length > 1))
                          _mayFade(_dragHandle(context, _dragHandleFor())),
                        if (_spec.sourceLook case final look?)
                          ExcludeSemantics(
                            child: _ZoomLook(look: _look, child: look),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_spec.sourceContent case final content?)
              Positioned.fill(
                key: const ValueKey('source content'),
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: MotionVisibility(visible: _liquid, child: content),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return _SheetScope(
      state: this,
      child: _DetentScope(
        state: this,
        detent: _detent,
        child: detached == null
            ? sheet
            : Padding(
                padding: EdgeInsets.only(
                  left: detached.left,
                  right: media.size.width - detached.right,
                ),
                child: sheet,
              ),
      ),
    );
  }
}

// A sheet as the presentation it stacks on reads it: a view over its motion
// and over what is stacked on it in turn.
final class _SheetPresence(final _SheetViewState _sheet)
    implements GlassStackedPresence {
  SheetMotion get _motion => _sheet.widget.sheet.motion;

  late final Listenable _changes = Listenable.merge([
    _motion.select((m) => (m.entry, m.dock, m.presence, m.dimming)),
    _sheet._stack,
  ]);

  @override
  double get entry => _motion.entry;

  @override
  double get dock => _motion.dock;

  @override
  double get recede => _motion.recede;

  @override
  double get dimming => _motion.dimming;

  @override
  PresenceStatus get presence => _motion.presence;

  @override
  double get stackedDimming => _sheet._stack._top?.dimming ?? 0;

  @override
  void addListener(VoidCallback listener) => _changes.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _changes.removeListener(listener);
}

// A sheet's capsule as a page in it reads it: a view over its motion that
// notifies only when the share or the height changes.
final class _SheetCapsule(final SheetMotion _motion)
    implements GlassSheetCapsule {
  late final MotionSelection<Object?> _changes = _motion.select(
    (m) => m.isLaidOut ? (m.capsule, m.capsuleHeight) : null,
  );

  @override
  double get share => _motion.isLaidOut ? _motion.capsule : 0;

  @override
  double get height => _motion.isLaidOut ? _motion.capsuleHeight : 0;

  @override
  void addListener(VoidCallback listener) => _changes.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _changes.removeListener(listener);
}
