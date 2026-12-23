part of 'bar.dart';

// A change of the bar waiting for the layout it heads to.
final class _Change(
  // The page whose layout the bar heads to; null is an empty bar.
  final GlassPageBarLink? page,
  final double time,
  // Null snaps.
  final BarTransition? spec, {
  // The bar starts empty: the page's groups appear in place.
  final bool fromEmpty = false,
  // The page's search turned: what comes in place comes from where it
  // would stand in the configuration the search leaves.
  final bool searchTurn = false,
}) {}

// A page's toolbar search as its bar lays it out.
final class _PageSearch() {
  // The page's lift its navigation bar rises out of the search's way by
  // (PageLift.searchingOf), or null.
  ValueNotifier<double>? searching;

  // What assistive technology reads for the close button, or null for the
  // localized "Close".
  String? closeLabel;

  // Ends the search, as the close button does; the field's slot sets it.
  VoidCallback? end;

  // The search item's controller, which says whether the search is open
  // while no slot hosts the field.
  GlassSearchController? controller;

  // The State of the field's slot while one is built: its motion then says
  // where the search stands.
  State? slot;

  // Whether the bar lays the page out focused: the field and its close
  // button above the keyboard, the other items gone.
  bool focused = false;

  // How high the keyboard stands under the focused layout.
  double keyboard = 0;

  // Whether the field stands away from its rest, or is on its way: from
  // the turn to the focus until it has come back.
  bool away = false;
}

// What a page's bar has no room for (_Bar._overflows).
typedef _Overflow = ({
  List<Object> items,
  bool more,
  bool titleMenu,
  bool titleFolds,
  double? truncatedTitle,
});

// A button the bar builds: an item of a page or the back button.
final class _Button {
  _Button.item(this.item, this.kind, {this.fills = false}) : back = null;
  _Button.back(_Back this.back)
    : item = null,
      kind = GlassBarButtonKind.back,
      fills = false;

  final GlassBarItem? item;
  final _Back? back;
  final GlassBarButtonKind kind;

  // Whether its capsule takes the room the bar leaves it, which it fills:
  // a title item, laid out as wide as its capsule settles, or a search
  // field, laid out as wide as it is drawn in each frame.
  final bool fills;

  // Whether it is a toolbar's search field.
  bool get field => kind == GlassBarButtonKind.field;
}

final class _Back({
  // The previous page title the page gives.
  required final String? title,
  // The page below's name.
  required final String? below,
  required final GlassBackButtonDisplayMode mode,
  required final VoidCallback onPressed,
}) {
  // What the button shows beside its chevron: only a previous page title
  // the page gives. On an iPhone UIKit 27.2 draws the chevron alone in
  // every mode whatever the page below is called; a short given title
  // showed beside it on iOS 27.0 (bars passport, back button).
  String? get shown => mode == GlassBackButtonDisplayMode.title ? title : null;

  // What assistive technology reads: in the title mode the page below's
  // name even when the chevron shows alone (a choice, not measured),
  // otherwise "Back".
  String labelIn(BuildContext context) => switch (mode) {
    GlassBackButtonDisplayMode.title => title ?? below ?? _back(context),
    _ => _back(context),
  };

  static String _back(BuildContext context) =>
      GlassLocalizations.of(context).backButtonLabel;
}

// The back button keeps one identity across pages: it stays when both
// pages have one.
const Object _backId = 'glass.back';

// A page's overflow button is its own: unlike the back button it never
// stays across a push.
const Object _moreId = 'glass.more';

Object _moreIdOf(GlassPageBarLink page) => (_moreId, page);

// A page's search close button.
const Object _closeId = 'glass.close';

Object _closeIdOf(GlassPageBarLink page) => (_closeId, page);

// The capsules of a toolbar's search field and of its close button keep one
// identity across the search's configurations and across pages: they pair
// by it, never by where they stand.
const Object _fieldCapsuleId = 'glass.search';
const Object _closeCapsuleId = 'glass.search.close';

// The page an item of a page's own identity belongs to.
GlassPageBarLink? _pageOf(Object id) => switch (id) {
  _PageId(:final page) => page,
  GlassBarItemId(:final id) => _pageOf(id),
  _ => null,
};

// One bar of a host: its motion, the changes waiting for their layouts,
// its glass and the buttons its view builds.
final class _Bar(final GlassBarHost host, final GlassBarKind kind) {
  late final BarItemMotion motion = BarItemMotion(
    spec: pushSpec,
    clock: host._clock,
  );

  // Only the navigation bar fades for a stacked search.
  ValueListenable<double>? get fade =>
      kind == GlassBarKind.navigation ? host._fade : null;

  late final MotionSelection<Object?> _steps = motion.select<Object?>(
    (_) => null,
    equals: (_, _) => false,
  );
  final List<_Change> changes = [];
  final Map<Object, BarItemFrame> itemFrames = {};
  final Map<Object, double> widths = {};

  // The size of each filling item's content: its rect in the layout of the
  // page that declares it, which it keeps while it leaves.
  final Map<Object, Size> _fillSizes = {};

  /// The size [item], which fills its capsule, lays its content out at: a
  /// title item where its capsule settles; a search field where it is
  /// drawn now.
  Size fillSizeOf(Object item) {
    if (buttons[item]?.field ?? false) {
      if (itemFrames[item] case final frame?) return frame.drawn;
      return _fillSizes[item] ??
          Size(metrics.titleItemMinWidth, metrics.capsuleHeight);
    }
    return _fillSizes[item] ??
        Size(
          math.max(0, metrics.titleItemMinWidth - 2 * metrics.capsulePadding),
          metrics.buttonHeight,
        );
  }

  final Map<(String, TextStyle?, bool), double> _backTitleWidths = {};

  // A back title is as wide as its page's bar draws it.
  static (String, TextStyle?, bool) _backTitleIn(
    GlassBarLook? look,
    String title,
  ) => (title, look?.itemStyle?.textStyle, look?.traits.boldText ?? false);

  // The buttons the bar knows, by identity; a leaving one keeps its last.
  final Map<Object, _Button> buttons = {};
  // Whether each prominent capsule's button has an action, by the
  // capsule's layout identity.
  final Map<Object, bool> prominent = {};
  // The capsules of items that draw no glass of their own, by the
  // capsule's layout identity.
  final Set<Object> bare = {};
  Set<Object> built = const {};
  Set<Object> measuredIds = const {};
  double width = 0;
  bool rtl = false;
  Element? view;

  GlassBarLook? _lookOf(GlassPageBarLink? page) => switch (kind) {
    GlassBarKind.navigation => page?._declaration?.look,
    GlassBarKind.toolbar => page?._toolbarLook,
  };

  // The look the bar wore at its last layout.
  GlassBarLook? _worn;

  /// What the bar draws its items with: the look of the page its last
  /// change heads to, else of the page it shows, else the one it wore last.
  /// The items take a page's look as its change starts; the glass of their
  /// capsules changes on the change's spring.
  GlassBarLook? get look {
    for (final change in changes.reversed) {
      if (_lookOf(change.page) case final look?) return look;
    }
    final slide = _navigation ? host._slideRule : null;
    return _lookOf(slide?.shows ?? host._shown) ?? _worn;
  }

  /// The tint of [item]'s capsule when it is prominent: its own, adjusted
  /// as `GlassTheme.tintOf` adjusts the theme's, else the [look]'s.
  Color? prominentTintOf(BuildContext context, GlassBarItem? item) =>
      switch (item) {
        GlassBarButton(:final tint?) => GlassTheme.tintOf(context, color: tint),
        _ => look?.tint,
      };

  // The frames follow the motion while the bar's items are on screen.
  _RenderBarItems? get items => _items;
  _RenderBarItems? _items;
  set items(_RenderBarItems? items) {
    if (_items == null && items != null) _steps.addRenderListener(publish);
    if (_items != null && items == null) _steps.removeRenderListener(publish);
    _items = items;
  }

  bool get _navigation => kind == GlassBarKind.navigation;

  // Whether the bar stood on a sliding page's layout at its last layout.
  bool _slid = false;

  /// What the overflow button is read as, in the view's language.
  String moreLabel = 'More';

  /// What a search's close button is read as, in the view's language, where
  /// its page gives no label of its own.
  String closeLabel = 'Close';

  // What each page's bar has no room for: the items, by identity, in the
  // order of its overflow menu; for a navigation bar, whether the title's
  // menu heads that menu, its title having no room left, and the width a
  // title with a menu truncates to.
  final Map<GlassPageBarLink, _Overflow> _overflows = {};

  BarCapsuleFrame? _capsuleOf(Object item) => motion.capsuleOf(item);

  // The items a presentation has taken over, whose capsules hide: those
  // whose zone's source an open menu holds, or whose zoom source a page or
  // sheet zoomed out of the item holds.
  Set<Object> _heldItems = const {};

  Set<Object> _heldItemsNow() {
    final zones = this.zones;
    if (zones == null) return const {};
    return {
      for (final frame in motion.items)
        if (zones.isSourceHidden(frame.id) ||
            (_inputs[frame.id]?.zoomHeld ?? false))
          frame.id,
    };
  }

  // A presentation took or let go of an item's zone or zoom source: the
  // capsule hides or shows in the same frame, and leaves at once if a
  // change of layout takes it out in that frame.
  void _heldChanged() {
    final held = _heldItemsNow();
    if (setEquals(held, _heldItems)) return;
    _heldItems = held;
    islands.leavesAtOnce = {
      for (final capsule in islandLayout)
        if (capsule.items.any((item) => held.contains(item.id)))
          for (final item in capsule.items)
            islandIdentityOf(capsule, item.id).$1,
    };
    if (items != null) publish();
    _islandsCut();
  }

  // The key of [item] where it stands alone in its capsule of the islands'
  // layout: its island takes the key's identity in the host's namespace.
  LocalKey? _loneKeyOf(Object item) {
    final key = _explicitKeyOf(item);
    if (key == null) return null;
    return _placeOf(item)?.items.length == 1 ? key : null;
  }

  // The capsule of the islands' layout [item] stands in, null for an item
  // on its way out of the bar.
  GlassBarCapsuleLayout? _placeOf(Object item) {
    for (final capsule in islandLayout) {
      if (capsule.items.any((each) => each.id == item)) return capsule;
    }
    return null;
  }

  /// The identity [item]'s island in [capsule] morphs by, and its namespace:
  /// a keyed item alone in its capsule takes its key's in the host's
  /// namespace, so glass of a page under the same id flies into it and out
  /// of it; any other takes one of the bar's own, new with each
  /// [islandsEpoch], in its container's.
  (Object, MotionNamespace?) islandIdentityOf(
    GlassBarCapsuleLayout capsule,
    Object item,
  ) => switch (_loneKeyOf(item)) {
    final ValueKey<Object?> key => (key.value ?? key, host.namespace),
    final key? => (key, host.namespace),
    null => ((islandsEpoch, capsule.segment, item), null),
  };

  /// Whether [item]'s identity draws elsewhere: glass of a page holds the
  /// key of an item alone in its capsule, whose island draws none, and its
  /// glyph hides with it.
  bool identityElsewhere(Object item) =>
      _loneKeyOf(item) != null && _inputs[item]?.island.bodyRect() == null;

  /// Whether a presentation has taken over the capsule [item] stands in: a
  /// menu of one of its items, or a page or sheet zoomed out of one, which
  /// draws the capsule itself while it holds it.
  bool inHeldCapsule(Object item) {
    if (_heldItems.isEmpty) return false;
    if (_placeOf(item) case final place?) {
      return place.items.any((each) => _heldItems.contains(each.id));
    }
    // An item on its way out hides with a held item that leaves the same
    // capsule: the capsule a page pushed out of the item takes with it.
    final capsule = _capsuleOf(item)?.id;
    return capsule != null &&
        _heldItems.any(
          (held) => _placeOf(held) == null && _capsuleOf(held)?.id == capsule,
        );
  }

  /// The glass of [item]'s capsule, as the bar's islands draw it.
  Glass capsuleGlassOf(BuildContext context, Object item) =>
      switch (_placeOf(item)) {
        final place? => glassOf(context, place.id, item),
        null => look?.glass ?? const Glass.regular(),
      };

  /// The glass of the capsule [capsule], where [item] stands in it: the
  /// bar's, tinted where the capsule is prominent.
  Glass glassOf(BuildContext context, Object capsule, Object item) {
    final glass = look?.glass ?? const Glass.regular();
    return switch (prominent[capsule]) {
      true => glass.withTint(prominentTintOf(context, buttons[item]?.item)),
      false => glass.withTint(look?.disabledTint),
      null => glass,
    };
  }

  /// Whether the menu of [item] shows.
  bool menuShows(Object item) => zones?.isSourceHidden(item) ?? false;

  /// What a menu of [item] grows out of, in [overlay]'s coordinates: the
  /// item's zone where the bar paints it, and the capsule around it.
  MenuSource? menuSource(Object item, RenderBox overlay) {
    final capsule = _capsuleOf(item);
    final zone = zoneRectOf(item);
    final global = _globalOf(item);
    if (capsule == null || zone == null || global == null) return null;
    Rect place(Rect rect) {
      final placed = global(rect);
      return Rect.fromPoints(
        overlay.globalToLocal(placed.topLeft),
        overlay.globalToLocal(placed.bottomRight),
      );
    }

    return MenuCapsuleSource(
      capsule: place(capsule.rect.shift(Offset(0, rowTop))),
      item: place(zone),
      height: metrics.buttonHeight,
      alone: capsuleItems(item).length < 2,
    );
  }

  /// Where [item]'s capsule is drawn now, in global coordinates: what a page
  /// or sheet zoomed out of the item grows out of and lands in
  /// ([GlassBarButton.zoomSource]); null while the bar paints no zone of
  /// the item.
  SourceGeometry? capsuleGeometryOf(Object item) {
    final capsule = _capsuleOf(item);
    final global = _globalOf(item);
    if (capsule == null || global == null) return null;
    final rect = global(capsule.rect.shift(Offset(0, rowTop)));
    return SourceGeometry(
      rect: rect,
      borderRadius: BorderRadius.circular(rect.shortestSide / 2),
    );
  }

  // Places a rect of the bar's in global coordinates, as the bar paints
  // [item]'s zone now; null while it paints none.
  Rect Function(Rect)? _globalOf(Object item) {
    final zone = zoneRectOf(item);
    final global = zones?.sourceOf(item).geometry?.rect;
    if (zone == null || global == null || zone.isEmpty) return null;
    final sx = global.width / zone.width;
    final sy = global.height / zone.height;
    return (rect) => Rect.fromLTRB(
      global.left + (rect.left - zone.left) * sx,
      global.top + (rect.top - zone.top) * sy,
      global.left + (rect.right - zone.left) * sx,
      global.top + (rect.bottom - zone.top) * sy,
    );
  }

  /// The box [item] takes input in: its slot across the capsule's height,
  /// where the motion paints it now, without its scale; a search field's as
  /// wide as it is drawn.
  Rect? zoneRectOf(Object item) {
    final frame = itemFrames[item];
    if (frame == null) return null;
    return Rect.fromCenter(
      center: frame.center,
      width: (buttons[item]?.field ?? false)
          ? frame.drawn.width
          : math.max(frame.size.width, widths[item] ?? 0),
      height: metrics.capsuleHeight,
    );
  }

  /// Where [item] lies for input and accessibility now: it takes none
  /// while it leaves, and fades with the item and the bar.
  InputZoneFrame? zoneFrameOf(Object item) {
    final frame = itemFrames[item];
    final rect = zoneRectOf(item);
    if (frame == null || rect == null) return null;
    return InputZoneFrame(
      rect,
      opacity: frame.presence * (fade?.value ?? 1),
      interactive: !frame.leaving,
      borderRadius: BorderRadius.circular(metrics.capsuleHeight / 2),
    );
  }

  /// The zones of the items: their states, focus and the source a menu
  /// grows out of and holds. The band that shows the bar owns it.
  InputZonesController<Object>? get zones => _zones;
  InputZonesController<Object>? _zones;
  set zones(InputZonesController<Object>? value) {
    if (identical(value, _zones)) return;
    _zones?.removeListener(_heldChanged);
    _zones = value?..addListener(_heldChanged);
  }

  /// Notifies when the items' frames move.
  final frames = _Frames();

  final Map<Object, _ItemInput> _inputs = {};

  /// The input of [item], kept across builds by its identity.
  _ItemInput inputOf(Object item) =>
      _inputs.putIfAbsent(item, () => _ItemInput(item));

  /// The band that owned [zones] goes: the bar's zones go with it.
  void letGo(InputZonesController<Object> zones) {
    if (identical(this.zones, zones)) this.zones = null;
    for (final input in _inputs.values) {
      if (identical(input._zones, zones)) input.detach();
    }
  }

  /// Forgets the input of items the bar no longer builds.
  void keepInputs(Iterable<Object> items) {
    final kept = items.toSet();
    _inputs.removeWhere((id, input) {
      if (kept.contains(id)) return false;
      input.detach();
      return true;
    });
  }

  /// The items of [item]'s capsule, [item] included, with their frames in it.
  List<(Object, Rect)> capsuleItems(Object item) {
    final capsule = _capsuleOf(item);
    if (capsule == null) return const [];
    final origin = capsule.rect.topLeft + Offset(0, rowTop);
    return [
      for (final MapEntry(key: id, value: frame) in itemFrames.entries)
        if (_capsuleOf(id)?.id == capsule.id)
          (
            id,
            Rect.fromCenter(
              center: frame.center - origin,
              width: frame.size.width,
              height: frame.size.height,
            ),
          ),
    ];
  }

  /// The size of [item]'s capsule.
  Size? capsuleSize(Object item) => _capsuleOf(item)?.rect.size;

  /// How the pressed capsule moves [item] with it, in the bar's
  /// coordinates, or null when [item] is not in it: as the capsule's pressed
  /// body carries what lies on it.
  Matrix4? liftOf(Object item) {
    final lift = _inputs[item]?.island.lift.value;
    final slice = islandSlices[item]?.shift(Offset(0, rowTop));
    if (lift == null || slice == null) return null;
    return Matrix4.translationValues(slice.left, slice.top, 0)
      ..multiply(lift)
      ..translateByDouble(-slice.left, -slice.top, 0, 1);
  }

  /// The bar's capsules and buttons: those of its [look], or iOS's before
  /// a page declared one.
  GlassBarMetrics get metrics =>
      look?.metrics ??
      (_navigation ? GlassBarMetrics.navigation : GlassBarMetrics.toolbar);

  // Whether the shown page's look changed what its capsules are.
  bool _restyled = false;

  /// Lays the shown page's capsules out again at once, at the metrics and
  /// in the glass of its new look, as the bar does for a new width.
  void restyle() {
    _restyled = true;
    rebuild();
  }

  /// The space between the bar's box and its outer capsules, as the bar's
  /// view last measured it ([glassBarSideInsetOf]).
  double sideInset = 0;

  /// The space between a toolbar's capsules and the bottom of the screen,
  /// as the bar's view last measured it.
  double bottomInset = 0;

  /// How far the bar's box reaches above its row: from a toolbar search's
  /// turn to the focus until its field is back, to the top of the screen
  /// ([reach]), so the field is hit wherever the keyboard has it. The box
  /// keeps its size meanwhile: the glass container in it carries its islands
  /// as the field rides on the keyboard, which it would not across a resize.
  double raise = 0;

  /// The height of the screen, as the bar's view last read it.
  double reach = 0;

  /// How far the bar's box reaches below its row meanwhile: to the bottom
  /// of the screen, where a field focused without a keyboard stands.
  double sink = 0;

  /// Where the bar's row stands in its box: [raise] below its top.
  double get rowTop => raise;

  /// The tuning of a change on a push or a pop: a navigation bar's own
  /// timing; for a toolbar, the standard timing of an item replacement (an
  /// approximation: a toolbar's push is filmed on the simulator only).
  BarTransition get pushSpec =>
      _navigation ? BarTransition.navigation : BarTransition.standard;

  /// The tuning of a change as [page] comes or goes: every bar of a page
  /// that [crossFades] changes in place ([BarTransition.crossFade]),
  /// a zooming page's navigation bar morphs with the card
  /// ([BarTransition.zoom]), and a toolbar that a pop ([popping])
  /// brings back shows its items at once
  /// ([BarTransition.toolbarPop]).
  BarTransition specAs(
    GlassPageBarLink page, {
    required bool crossFades,
    bool popping = false,
  }) => crossFades
      ? BarTransition.crossFade
      : _navigation && !page._slides
      ? BarTransition.zoom
      : !_navigation && popping
      ? BarTransition.toolbarPop
      : pushSpec;

  void enqueue(_Change change) {
    changes.add(change);
    rebuild();
  }

  // Whether the view builds again in its items' resolve phase.
  bool _rebuildInResolve = false;

  /// Builds the view again in this frame. While the framework builds or
  /// lays out (a page declares as it builds, maybe under the app's
  /// LayoutBuilder; the bar's own layout applies a change), marking the
  /// view would assert or wait for the next frame: the items' resolve phase
  /// marks it instead, and it builds and lays out again in the same frame.
  void rebuild() {
    final view = this.view;
    if (view == null || !view.mounted) return;
    final items = _items;
    if (items != null &&
        items.attached &&
        SchedulerBinding.instance.schedulerPhase ==
            SchedulerPhase.persistentCallbacks) {
      _rebuildInResolve = true;
      items.scheduleResolve();
      return;
    }
    view.markNeedsBuild();
  }

  /// The items' resolve phase: withdrawals still waiting apply, the pages
  /// take their title rooms, and the view builds again if a change asked
  /// for it during the frame.
  void resolve() {
    host._drainWithdrawals();
    giveRooms();
    if (_islandsDirty) {
      _islandsDirty = false;
      islandsView?.markNeedsBuild();
    }
    if (!_rebuildInResolve) return;
    _rebuildInResolve = false;
    final view = this.view;
    if (view != null && view.mounted) view.markNeedsBuild();
  }

  // A page's sides and runs, made once while what they are made of holds:
  // its declarations, its route and the page below, whose title names the
  // back button. Several reads a frame (the roster, the buttons, the
  // layout) share them, and so do the frames between two declarations.
  final _madeOf = Expando<_Made>();

  /// The title rooms the latest layout computed, which the pages take in
  /// the frame's resolve phase ([giveRooms]).
  List<(GlassPageBarLink, GlassTitleRoom)> pendingRooms = const [];

  /// Gives the pages the title rooms the latest layout computed.
  void giveRooms() {
    final rooms = pendingRooms;
    pendingRooms = const [];
    for (final (page, room) in rooms) {
      if (host._pages.contains(page)) page.titleRoom.value = room;
    }
  }

  /// Takes the content widths the view measured in a bar [width] wide and
  /// applies the waiting changes, each at its own time.
  void measured(
    Map<Object, double> widths,
    double width, {
    required bool rtl,
    required double sideInset,
    double bottomInset = 0,
  }) {
    final resized =
        width != this.width ||
        rtl != this.rtl ||
        sideInset != this.sideInset ||
        bottomInset != this.bottomInset ||
        _restyled;
    final wider = this.width == 0 || rtl != this.rtl ? 0.0 : width - this.width;
    this.width = width;
    this.rtl = rtl;
    this.sideInset = sideInset;
    this.bottomInset = bottomInset;
    _restyled = false;
    this.widths.addAll(widths);
    if (widths[_backId] case final backWidth?) {
      if (buttons[_backId]?.back?.shown case final shown?) {
        _backTitleWidths[_backTitleIn(look, shown)] = backWidth;
      }
    }
    final stood = host._shown?._layouts[kind];
    final pages = host._measured(this).toList();
    final rooms = <(GlassPageBarLink, GlassTitleRoom)>[];
    prominent.clear();
    bare.clear();
    var overflowChanged = false;
    for (final page in pages) {
      final runs = this.runs(page);
      final before = _overflows[page];
      final (:layout, overflow: after) = _layoutOf(page, runs);
      page._layouts[kind] = layout;
      for (final capsule in layout) {
        for (final item in capsule.items) {
          if (buttons[item.id]?.fills ?? false) {
            _fillSizes[item.id] = item.rect.size;
          }
        }
      }
      if (after == null) {
        _overflows.remove(page);
      } else {
        _overflows[page] = after;
      }
      if (!listEquals(before?.items, after?.items) ||
          before?.titleFolds != after?.titleFolds) {
        overflowChanged = true;
      }
      // The layout lists trailing capsules from the edge in, so a capsule
      // is found by its buttons, not by its place in [runs].
      final tinted = {
        for (final run in runs)
          for (final capsule in run)
            if (capsule.first case (
              final id,
              final button && _Button(item: GlassBarButton(prominent: true)),
            ))
              id: _actionOf(button).enabled,
      };
      final alone = {
        for (final run in runs)
          for (final capsule in run)
            if (capsule.first case (final id, final button)
                when !(button.item?.sharesBackground ?? true))
              id,
      };
      for (final capsule in layout) {
        for (final item in capsule.items) {
          if (tinted[item.id] case final enabled?) {
            prominent[capsule.id] = enabled;
          }
          if (alone.contains(item.id)) bare.add(capsule.id);
        }
      }
      if (_navigation) {
        final room = _titleRoomOf(_overflows[page], layout);
        if (page.titleRoom.value != room) rooms.add((page, room));
      }
    }
    _overflows.removeWhere((page, _) => !pages.contains(page));
    // The overflow buttons' menus list what the layout put in them.
    if (overflowChanged) rebuild();
    // The titles are laid out in their pages, which this layout must not
    // touch: they take their room in the frame's resolve phase, and lay
    // out again in this frame.
    pendingRooms = rooms;
    _worn = look;
    if (wider != 0) _widened(wider);
    final pending = List.of(changes);
    changes.clear();
    final slide = _navigation ? host._slideRule : null;
    if (slide != null || _slid) {
      // A sliding bar stands on the layout of the page that has one, and
      // on the shown page's once it stops.
      _slid = slide != null;
      final layout = (slide?.shows ?? host._shown)?._layouts[kind] ?? const [];
      motion.setLayout(host._now, layout, animated: false);
      _islandsHeadTo(layout, null, host._now);
      publish();
      return;
    }
    for (final change in pending) {
      final page = change.page;
      final target = page?._layouts[kind] ?? const <GlassBarCapsuleLayout>[];
      if (change.fromEmpty) {
        motion.setLayout(change.time, const [], animated: false);
      }
      final from = change.searchTurn && page != null
          ? _searchOrigins(page)
          : const <GlassBarCapsuleLayout>[];
      motion.setLayout(
        change.time,
        target,
        animated: change.spec != null,
        transition: change.spec,
        from: from,
      );
      _islandsHeadTo(
        target,
        change.fromEmpty ? null : change.spec,
        change.time,
        from: from,
      );
    }
    final layout = host._shown?._layouts[kind] ?? const [];
    final moved = stood != null && !listEquals(stood, layout);
    if (pending.isEmpty && (resized || moved)) {
      // An item that changes its width during a change heads to its new place
      // on the change's own springs, as all the others go on to theirs.
      final spec = resized || motion.isSettled ? null : motion.spec;
      motion.setLayout(
        host._now,
        layout,
        animated: spec != null,
        transition: spec,
      );
      _islandsHeadTo(layout, spec, host._now);
    }
    if (_navigation && host._swiped != null) host._drift();
    _raised();
    publish();
  }

  // The bar is [by] wider: every capsule goes with its end of the bar at once,
  // its items and its glass, and a change in the same layout starts from
  // there.
  void _widened(double by) {
    motion.shiftSegments(host._now, (segment) => _withEnd(segment, by));
    islandLayout = [
      for (final capsule in islandLayout)
        _movedBy(capsule, _withEnd(capsule.segment, by)),
    ];
    islandSlices = _slicesIn(islandLayout);
    _islandsWidened += by;
  }

  // How far a capsule of [segment] goes as the bar gets [by] wider.
  Offset _withEnd(Object? segment, double by) => Offset(
    by *
        switch (segment) {
          GlassBarSegment.leading => rtl ? 1 : 0,
          GlassBarSegment.trailing => rtl ? 0 : 1,
          _ => 0.5,
        },
    0,
  );

  // How much wider the bar got since its islands were last built.
  double _islandsWidened = 0;

  /// Carries the glass with the ends of the bar, in the build of the islands
  /// after the bar got wider.
  void carryWidened() {
    final by = _islandsWidened;
    if (by == 0) return;
    _islandsWidened = 0;
    islands.carryUnions(
      (union) =>
          union is _CapsuleUnion ? _withEnd(union.segment, by) : Offset.zero,
    );
  }

  // Each item's slice of its capsule in [layout].
  static Map<Object, Rect> _slicesIn(List<GlassBarCapsuleLayout> layout) => {
    for (final capsule in layout)
      for (final (item, slice) in _slicesOf(capsule)) item: slice,
  };

  /// Runs the changes of the bar's islands on the bar's transitions, and
  /// nothing else of the frame on them.
  final islands = GlassContainerController()..ownWidth();

  /// How far the islands' places moved since they were last built, all of
  /// them alike: their build carries their glass that far
  /// ([GlassContainerController.carry]), in the frame that moves them.
  Offset islandsCarry = Offset.zero;

  /// The builder of the bar's islands, which the bar marks once it has
  /// measured and moved them.
  Element? islandsView;

  // Whether the islands build again in the items' resolve phase.
  bool _islandsDirty = false;

  // Builds the islands again in this frame, as [rebuild] builds the view:
  // in the items' resolve phase while the framework builds or lays out.
  void _rebuildIslands() {
    final items = _items;
    if (items != null &&
        items.attached &&
        SchedulerBinding.instance.schedulerPhase ==
            SchedulerPhase.persistentCallbacks) {
      _islandsDirty = true;
      items.scheduleResolve();
      return;
    }
    if (islandsView case final view? when view.mounted) view.markNeedsBuild();
  }

  /// The capsules the bar's islands stand at.
  List<GlassBarCapsuleLayout> islandLayout = const [];

  /// Each item's slice of its capsule in [islandLayout], where its island
  /// stands, in the bar's coordinates.
  Map<Object, Rect> islandSlices = const {};

  final Set<_RenderLean> _leans = {};

  /// How [item]'s island leans with its capsule toward the page below while
  /// a finger drags its page, in the island's coordinates: null while the
  /// capsule stands where it is laid out.
  Matrix4? leanOf(Object item) {
    final slice = islandSlices[item];
    if (slice == null) return null;
    for (final capsule in islandLayout) {
      if (!capsule.items.any((each) => each.id == item)) continue;
      final from = capsule.rect;
      final to = motion.leaning(item, from);
      if (to == from || from.isEmpty) return null;
      final sx = to.width / from.width;
      final sy = to.height / from.height;
      return Matrix4.translationValues(
        to.left + (slice.left - from.left) * sx - slice.left,
        to.top + (slice.top - from.top) * sy - slice.top,
        0,
      )..scaleByDouble(sx, sy, 1, 1);
    }
    return null;
  }

  // The capsules lean further, or go home as the finger lifts: each island
  // paints where it leans, and its container, which reads where its
  // islands are painted every frame, cuts a lean that follows the finger
  // and slides the islands home on its spring, unless the change the lift
  // commits asks for its own.
  void _leaned({required bool follows}) {
    if (follows) {
      islands.cut();
    } else {
      islands.animate();
    }
    for (final lean in _leans) {
      lean.markNeedsPaint();
    }
  }

  /// The islands' generation: a change in place gives the bar new islands,
  /// so every island goes and every one comes, the ones of items both
  /// layouts have included, and no glass moves between them.
  int islandsEpoch = 0;

  // The islands head to [layout] on the change [spec] times from [time],
  // or at once with none. A change that moves no island cuts what it does
  // change, a capsule's tint as its button turns on or off, as the bar's
  // capsules did. One that no item survives starts when a group that comes
  // or goes in place does, the others when a capsule's frame moves (bars
  // passport, "Spec - per-segment transitions").
  void _islandsHeadTo(
    List<GlassBarCapsuleLayout> layout,
    BarTransition? spec,
    double time, {
    List<GlassBarCapsuleLayout> from = const [],
  }) {
    final was = {for (final capsule in islandLayout) capsule.id};
    final slices = _slicesIn(layout);
    final moves =
        !mapEquals(slices, islandSlices) ||
        !listEquals(
          [for (final capsule in layout) capsule.id],
          [for (final capsule in islandLayout) capsule.id],
        );
    final survives = islandSlices.keys.any(slices.containsKey);
    islandLayout = layout;
    islandSlices = slices;
    if (spec == null || !moves && !spec.inPlace) {
      _islandsCut();
      return;
    }
    if (spec.inPlace) islandsEpoch++;
    // A capsule that comes in comes from its place in [from], as its items
    // do ([BarItemMotion.setLayout]).
    final row = Offset(0, rowTop);
    islands.animate(
      unionOrigins: {
        for (final capsule in from)
          if (!was.contains(capsule.id))
            _CapsuleUnion(islandsEpoch, capsule.id, capsule.segment): capsule
                .rect
                .shift(row),
      },
      change: GlassContainerChange(
        variant: spec.glassVariant,
        matches: !spec.inPlace && spec.grows,
        cutsUnmatchedInserts: spec.appearsAtOnce,
        delay: math.max(
          0,
          time + (survives ? spec.frameDelay : spec.segmentDelay) - host._now,
        ),
      ),
      animation: spec.inPlace ? spec.frameAnimation : null,
    );
    _rebuildIslands();
  }

  void _islandsCut() {
    islands.cut();
    _rebuildIslands();
  }

  // The space between the bar's box and a focused search, and its outer
  // capsules: the search's own inset, where the bar's is the rest's.
  double get _focusedInset => math.max(
    0,
    sideInset - (SearchTuning.restInset - SearchTuning.focusedSideInset),
  );

  /// [page]'s search turned toward the focus or back, with the keyboard
  /// [keyboard] high: the bar lays the page out focused or at rest, and the
  /// shown page's bar heads there on the search's spring, from this frame,
  /// where its glass can start too.
  void searchTurned(
    GlassPageBarLink page, {
    required bool focused,
    required double keyboard,
  }) {
    final search = page._search;
    if (search == null || search.focused == focused) return;
    search.focused = focused;
    search.keyboard = keyboard;
    if (focused) search.away = true;
    _raised();
    if (identical(page, host._shown)) {
      enqueue(
        _Change(page, host._now, BarTransition.search, searchTurn: true),
      );
    } else {
      rebuild();
    }
  }

  /// The keyboard under [page]'s focused search stands [keyboard] high now:
  /// the field and its close button move with it at once, on their way.
  void searchKeyboard(GlassPageBarLink page, double keyboard) {
    final search = page._search;
    if (search == null || !search.focused || search.keyboard == keyboard) {
      return;
    }
    final offset = Offset(0, search.keyboard - keyboard);
    search.keyboard = keyboard;
    final layout = page._layouts[kind];
    if (layout == null ||
        _items == null ||
        changes.isNotEmpty ||
        !identical(page, host._shown)) {
      rebuild();
      return;
    }
    final moved = [for (final capsule in layout) _movedBy(capsule, offset)];
    page._layouts[kind] = moved;
    motion.shiftItems(host._now, [
      for (final capsule in layout)
        for (final item in capsule.items) item.id,
    ], offset);
    islandsCarry += offset;
    islandLayout = moved;
    islandSlices = _slicesIn(moved);
    _rebuildIslands();
    publish();
  }

  /// [page]'s search, while no slot hosts its field, stands as its
  /// controller has it: open, focused over no keyboard; closed, at rest.
  /// The bar reads it before it builds the page's items, so a field built
  /// again (its page shown again after a push, its tab chosen again) starts
  /// where its search stands, with no turn, and whatever change heads to
  /// the page heads to that layout.
  void standAsControlled(GlassPageBarLink page) {
    final search = _navigation ? null : page._search;
    if (search == null || search.slot != null) return;
    final open = search.controller?.isOpen ?? false;
    search
      ..focused = open
      ..away = open
      ..keyboard = 0;
  }

  /// [page]'s search field left the bar, its search closed: the page
  /// stands at rest at once.
  void searchGone(GlassPageBarLink page) {
    final search = page._search;
    if (search == null) return;
    search.end = null;
    if (!search.focused && !search.away) return;
    search
      ..focused = false
      ..away = false
      ..keyboard = 0;
    _raised();
    if (identical(page, host._shown)) {
      enqueue(_Change(page, host._now, null));
    } else {
      rebuild();
    }
  }

  /// [page]'s search field is back where it rests.
  void searchReturned(GlassPageBarLink page) {
    final search = page._search;
    if (search == null || search.focused || !search.away) return;
    search.away = false;
    _raised();
  }

  // The bar's box reaches over the screen while the search of a page it
  // lays out stands away from its rest.
  void _raised() {
    final away = host
        ._measured(this)
        .any((page) => page._search?.away ?? false);
    final raise = away
        ? math.max<double>(0, reach - metrics.capsuleHeight - bottomInset)
        : 0.0;
    final sink = away ? bottomInset : 0.0;
    if (raise == this.raise && sink == this.sink) return;
    this.raise = raise;
    this.sink = sink;
    rebuild();
    _rebuildIslands();
  }

  // Where what comes in place as [page]'s search turns comes from: as it
  // turns to the focus, the close button from its place in the layout at
  // rest; as it turns back, the items from theirs in the focused layout
  // over no keyboard (search passport, "Spec - bottom search toolbar").
  List<GlassBarCapsuleLayout> _searchOrigins(GlassPageBarLink page) {
    final made = _made(page);
    final focused = made.focused;
    if (focused == null) return const [];
    return (page._search?.focused ?? false)
        ? _layoutOf(page, focused, inset: sideInset, top: 0).layout
        : _layoutOf(
            page,
            made.runs,
            inset: _focusedInset,
            top: bottomInset - SearchTuning.keyboardGap,
          ).layout;
  }

  static GlassBarCapsuleLayout _movedBy(
    GlassBarCapsuleLayout capsule,
    Offset offset,
  ) => GlassBarCapsuleLayout(
    capsule.id,
    capsule.rect.shift(offset),
    items: [
      for (final item in capsule.items)
        GlassBarItemLayout(item.id, item.rect.shift(offset)),
    ],
    segment: capsule.segment,
    anonymous: capsule.anonymous,
  );

  // A search field never goes into the overflow menu, where nothing could
  // stand for it, while anything else can.
  static const int _fieldPriority = 1 << 30;

  // A page's capsules and what its overflow menu holds, from the bar's
  // measures; it writes nothing. A toolbar whose search is focused stands
  // [_focusedInset] from its sides and above the keyboard; [inset] and
  // [top] place [runs] elsewhere.
  ({List<GlassBarCapsuleLayout> layout, _Overflow? overflow}) _layoutOf(
    GlassPageBarLink page,
    List<List<List<(Object, _Button)>>> runs, {
    double? inset,
    double? top,
  }) {
    final metrics = _lookOf(page)?.metrics ?? this.metrics;
    final gaps = _made(page).gaps;
    final search = _navigation ? null : page._search;
    final focused = search?.focused ?? false;
    final side = inset ?? (focused ? _focusedInset : sideInset);
    final rowTop =
        top ??
        (focused
            ? bottomInset - search!.keyboard - SearchTuning.keyboardGap
            : 0.0);
    // A title item's capsule is as wide as [title] at least.
    var title = metrics.titleItemMinWidth;
    List<GlassBarCapsuleSpec> specs(List<List<(Object, _Button)>> run) => [
      for (final capsule in run)
        if (capsule case [(final id, final button)] when button.fills)
          GlassBarCapsuleSpec(
            flexible: true,
            spaceBefore: gaps[id] ?? 0,
            [
              if (button.field)
                GlassBarButtonSpec(
                  id,
                  metrics.titleItemMinWidth,
                  GlassBarButtonKind.field,
                )
              else
                GlassBarButtonSpec(
                  id,
                  math.max(0, title - 2 * metrics.capsulePadding),
                  GlassBarButtonKind.custom,
                ),
            ],
          )
        else
          GlassBarCapsuleSpec(spaceBefore: gaps[capsule.first.$1] ?? 0, [
            for (final (id, button) in capsule)
              GlassBarButtonSpec(
                id,
                button.kind == GlassBarButtonKind.back
                    ? _backLabelWidth(page, widths[id] ?? 0, button.back!)
                    : widths[id] ?? 0,
                button.kind,
              ),
          ]),
    ];
    if (runs.isEmpty) return (layout: const [], overflow: null);
    var leading = specs(runs.first);
    var trailing = runs.length > 1
        ? specs(runs.last)
        : const <GlassBarCapsuleSpec>[];
    var center = [for (var i = 1; i < runs.length - 1; i++) specs(runs[i])];
    _Overflow? overflowed;
    final more = _moreIdOf(page);
    final moreSpec = GlassBarButtonSpec(
      more,
      widths[more] ?? _MoreGlyph._width,
      GlassBarButtonKind.icon,
    );
    List<int> priorities(List<List<(Object, _Button)>> run) => [
      for (final capsule in run)
        for (final (_, button) in capsule)
          if (button.field)
            _fieldPriority
          else
            (button.item?.visibilityPriority ?? GlassBarItemPriority.normal)
                .value,
    ];
    // The buttons that stand in a capsule of their own.
    Set<Object> apart(Iterable<List<(Object, _Button)>> capsules) => {
      for (final capsule in capsules)
        for (final (id, button) in capsule)
          if (button.item case final item?
              when (item is GlassBarButton && item.prominent) ||
                  !item.sharesBackground)
            id,
    };
    if (!_navigation) {
      final overflow = overflowGlassToolbar(
        leading: leading,
        center: center,
        trailing: trailing,
        priorities: [
          priorities(runs.first),
          for (var i = 1; i < runs.length - 1; i++) priorities(runs[i]),
          if (runs.length > 1) priorities(runs.last) else const <int>[],
        ],
        more: moreSpec,
        width: width,
        leadingInset: side,
        trailingInset: side,
        metrics: metrics,
        apart: apart(runs.expand((run) => run)),
      );
      if (overflow.more) {
        leading = overflow.leading;
        center = overflow.center;
        trailing = overflow.trailing;
        overflowed = (
          items: overflow.overflowed,
          more: true,
          titleMenu: false,
          titleFolds: false,
          truncatedTitle: null,
        );
      }
    }
    if (_sides(page) case final sides? when _mayOverflow(page)) {
      final declaration = page._declaration!;
      final titleMenu = declaration.titleMenu != null;
      final titleItem = sides.title.isNotEmpty;
      // A plain title's own width moves no item: only that the row has one
      // counts.
      final natural = titleItem
          ? title
          : !declaration.titled
          ? 0.0
          : titleMenu
          ? page.titleBox?.getMaxIntrinsicWidth(double.infinity) ?? 0
          : glassBarTitleMinWidth;
      final overflow = overflowGlassNavigationBar(
        fixed: specs(sides.fixed),
        leading: specs(sides.leading),
        trailing: trailing,
        leadingPriorities: priorities(sides.leading),
        trailingPriorities: priorities(sides.trailing),
        more: moreSpec,
        width: width,
        leadingInset: sideInset,
        trailingInset: sideInset,
        metrics: metrics,
        title: natural,
        titleKind: titleItem
            ? GlassBarTitleKind.item
            : titleMenu
            ? GlassBarTitleKind.menu
            : GlassBarTitleKind.text,
        regularWidth: declaration.regularWidth,
        apart: apart(sides.trailing),
      );
      leading = overflow.leading;
      trailing = overflow.trailing;
      if (titleItem && overflow.title < title) {
        title = math.max(0, overflow.title);
        center = [for (var i = 1; i < runs.length - 1; i++) specs(runs[i])];
      }
      overflowed = (
        items: overflow.overflowed,
        more: overflow.more,
        titleMenu: titleMenu,
        titleFolds: titleMenu && natural > 0 && overflow.title <= 0,
        truncatedTitle: titleMenu && overflow.title < natural
            ? overflow.title
            : null,
      );
    }
    final layout = layoutGlassBar(
      leading: leading,
      trailing: trailing,
      center: center,
      width: width,
      top: rowTop,
      leadingInset: side,
      trailingInset: side,
      metrics: metrics,
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    );
    if (search == null) return (layout: layout, overflow: overflowed);
    final fields = {
      for (final run in runs)
        for (final capsule in run)
          for (final (id, button) in capsule)
            if (button.field) id,
    };
    final close = _closeIdOf(page);
    return (
      layout: [
        for (final capsule in layout)
          switch (capsule.items) {
            [final item] when fields.contains(item.id) || item.id == close =>
              GlassBarCapsuleLayout(
                fields.contains(item.id) ? _fieldCapsuleId : _closeCapsuleId,
                capsule.rect,
                items: capsule.items,
                segment: capsule.segment,
              ),
            _ => capsule,
          },
      ],
      overflow: overflowed,
    );
  }

  double _backLabelWidth(GlassPageBarLink page, double built, _Back back) {
    final shown = back.shown;
    if (shown == null) return 0;
    final width = _backTitleWidths[_backTitleIn(_lookOf(page), shown)] ?? built;
    return math.max(
      0,
      width -
          metrics.backChevronInset -
          metrics.backChevronWidth -
          metrics.backChevronGap -
          metrics.backTrailingPadding,
    );
  }

  /// The space between an inline title and the capsules beside it
  /// (`titleControlPadding`).
  static const double _titleControlPadding = 12;

  // The room of a page's title in [layout]: none once the bar has
  // overflowed for a plain title, or a title with a menu has none left;
  // a title with a menu truncated keeps only its width of it.
  GlassTitleRoom _titleRoomOf(
    _Overflow? overflow,
    List<GlassBarCapsuleLayout> layout,
  ) {
    if (overflow != null &&
        (overflow.titleFolds || (overflow.more && !overflow.titleMenu))) {
      return (start: sideInset, end: sideInset);
    }
    final room = _roomOf(layout);
    final title = overflow?.truncatedTitle;
    if (title == null || room.end - room.start <= title) return room;
    return rtl
        ? (start: room.end - title, end: room.end)
        : (start: room.start, end: room.start + title);
  }

  GlassTitleRoom _roomOf(List<GlassBarCapsuleLayout> layout) {
    const padding = _titleControlPadding;
    var start = sideInset;
    var end = width - sideInset;
    for (final capsule in layout) {
      final leading = capsule.segment == GlassBarSegment.leading;
      if (leading != rtl) {
        start = math.max(start, capsule.rect.right + padding);
      } else {
        end = math.min(end, capsule.rect.left - padding);
      }
    }
    return (start: start, end: end);
  }

  void publish() {
    _heldItems = _heldItemsNow();
    itemFrames.clear();
    final row = Offset(0, rowTop);
    for (final frame in motion.items) {
      itemFrames[frame.id] = row == Offset.zero ? frame : frame.movedBy(row);
    }
    items?.moved();
    frames.notify();
    final ids = {for (final f in motion.items) f.id};
    // A new item joins the roster; one that has left drops from it.
    if (!built.containsAll(ids) ||
        built.difference(ids).difference(measuredIds).isNotEmpty) {
      rebuild();
    }
  }
}

/// Tells the bar's zones that its items moved.
final class _Frames() implements Listenable {
  final List<VoidCallback> _listeners = [];

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  void notify() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}

// A navigation bar's sides: the leading capsules that always stay, the
// page's own leading capsules and the trailing ones.
typedef _Sides = ({
  List<List<(Object, _Button)>> fixed,
  List<List<(Object, _Button)>> leading,
  List<List<(Object, _Button)>> title,
  List<List<(Object, _Button)>> trailing,
});

// A page's sides and runs with what they were made from.
final class _Made(
  final List<Object?> from,
  final _Sides? sides,
  // The runs at rest.
  final List<List<List<(Object, _Button)>>> runs,
  // The room fixed spacers leave before capsules, by their first button.
  final Map<Object, double> gaps, {
  // A toolbar's runs while its search is focused: its field in its run,
  // and the close button at the end of the last run; null without a
  // search.
  final List<List<List<(Object, _Button)>>>? focused,
});
