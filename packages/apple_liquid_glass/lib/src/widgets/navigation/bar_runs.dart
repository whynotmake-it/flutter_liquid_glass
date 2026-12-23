part of 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';

/// How a bar makes each page's runs, sides and roster of buttons from its
/// declarations.
extension _BarRuns on _Bar {
  /// The runs of [page]'s bar, each a list of capsules with the identities
  /// of their buttons: a navigation bar's leading and trailing sides, a
  /// toolbar's runs between flexible spaces, or its search field and close
  /// button while its search is focused; a repeated identity is numbered
  /// across the whole bar.
  List<List<List<(Object, _Button)>>> runs(GlassPageBarLink page) {
    final made = _made(page);
    return (page._search?.focused ?? false)
        ? made.focused ?? made.runs
        : made.runs;
  }

  _Made _made(GlassPageBarLink page) {
    final below = page._below;
    final from = [
      page._declaration,
      page._toolbar,
      page.route,
      below,
      below?._declaration,
      below?._title,
      page._search,
      page._search?.closeLabel ?? closeLabel,
    ];
    final made = _madeOf[page];
    if (made != null && _identicalAll(made.from, from)) return made;
    final gaps = <Object, double>{};
    final sides = _navigation ? _makeSides(page, gaps) : null;
    final runs = _navigation
        ? [
            if (sides != null) ...[
              [...sides.fixed, ...sides.leading],
              if (sides.title.isNotEmpty) sides.title,
              sides.trailing,
            ],
          ]
        : _toolbarRuns(page, gaps);
    return _madeOf[page] = _Made(
      from,
      sides,
      runs,
      gaps,
      focused: page._search == null ? null : _focusedRuns(page, runs),
    );
  }

  // A toolbar's runs while its search is focused: in each run only the
  // field's capsule, and the close button at the end of the last run, as
  // UIKit's active search shows the field and its close button alone.
  List<List<List<(Object, _Button)>>> _focusedRuns(
    GlassPageBarLink page,
    List<List<List<(Object, _Button)>>> runs,
  ) {
    final label = page._search?.closeLabel ?? closeLabel;
    final close = (
      _closeIdOf(page),
      _Button.item(
        GlassBarButton(
          // As wide as the bar's icons, the cross as the field's own close
          // button draws it: its capsule is as round as theirs.
          icon: GlassCloseIcon(size: Size.square(metrics.iconSize)),
          semanticLabel: label,
          onPressed: () => page._search?.end?.call(),
        ),
        GlassBarButtonKind.icon,
      ),
    );
    // A run left empty would still stand a group's gap from the others.
    final kept = [
      for (final run in runs)
        if (run.where((capsule) => capsule.any((b) => b.$2.field)).toList()
            case final fields when fields.isNotEmpty)
          fields,
    ];
    if (kept.isEmpty) return const [];
    return [
      ...kept.take(kept.length - 1),
      [
        ...kept.last,
        [close],
      ],
    ];
  }

  static bool _identicalAll(List<Object?> a, List<Object?> b) {
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }

  List<List<List<(Object, _Button)>>> _toolbarRuns(
    GlassPageBarLink page,
    Map<Object, double> gaps,
  ) {
    final items = page._toolbar;
    if (items == null) return const [];
    final seen = <Object, int>{};
    final runs = <List<GlassBarEntry>>[[]];
    for (final entry in items) {
      if (entry is GlassBarSpacer && entry.flexible) {
        runs.add([]);
      } else {
        runs.last.add(entry);
      }
    }
    return [for (final run in runs) _capsules(page, run, seen, gaps)];
  }

  _Sides? _sides(GlassPageBarLink page) => _made(page).sides;

  _Sides? _makeSides(GlassPageBarLink page, Map<Object, double> gaps) {
    final declaration = page._declaration;
    if (declaration == null) return null;
    final seen = <Object, int>{};
    final supplement = declaration.leadingSupplement;
    return (
      fixed: [
        if (declaration.beforeBack case final item?)
          ..._capsules(page, [item], seen, gaps),
        if ((supplement == null && declaration.leading.isEmpty) ||
            declaration.leadingSupplementsBack)
          ..._back(page, declaration),
        if (supplement != null) ..._capsules(page, [supplement], seen, gaps),
      ],
      leading: _capsules(page, declaration.leading, seen, gaps),
      title: [
        for (final capsule in _capsules(
          page,
          [?declaration.titleItem],
          seen,
          gaps,
        ))
          [
            for (final (id, button) in capsule)
              (id, _Button.item(button.item, button.kind, fills: true)),
          ],
      ],
      trailing: _capsules(page, declaration.trailing, seen, gaps),
    );
  }

  List<List<(Object, _Button)>> _back(
    GlassPageBarLink page,
    GlassBarDeclaration declaration,
  ) {
    final back = page.back;
    if (back == null) return const [];
    final below = page._below;
    return [
      [
        (
          _backId,
          _Button.back(
            _Back(
              title: declaration.previousPageTitle,
              below: below?._declaration?.title ?? below?._title,
              mode: declaration.backButtonDisplayMode,
              onPressed: back,
            ),
          ),
        ),
      ],
    ];
  }

  // [entries] as capsules; the room a fixed spacer leaves goes into [gaps]
  // under the first button after it.
  List<List<(Object, _Button)>> _capsules(
    GlassPageBarLink page,
    List<GlassBarEntry> entries,
    Map<Object, int> seen,
    Map<Object, double> gaps,
  ) {
    final out = <List<(Object, _Button)>>[];
    var run = <(Object, _Button)>[];
    var space = 0.0;
    void close() {
      if (run.isNotEmpty) out.add(run);
      run = [];
    }

    void leave(Object id) {
      if (space <= 0) return;
      gaps[id] = space;
      space = 0;
    }

    for (final entry in entries) {
      switch (entry) {
        case GlassBarSpacer(:final width):
          close();
          space += width;
        case GlassBarItem():
          final identity = _ItemIdentity.of(entry);
          final n = seen[identity] = (seen[identity] ?? -1) + 1;
          // A search field is its page's own: its search goes with it.
          final base = identity.crossesPages && entry is! GlassBarSearchItem
              ? identity
              : _PageId(page, identity);
          final id = n == 0 ? base : GlassBarItemId(base, n);
          if (entry is GlassBarSearchItem) {
            close();
            leave(id);
            out.add([
              (id, _Button.item(entry, GlassBarButtonKind.field, fills: true)),
            ]);
            continue;
          }
          final (kind, prominent) = switch (entry) {
            GlassBarCustomItem() || GlassBarSearchItem() => (
              GlassBarButtonKind.custom,
              false,
            ),
            GlassBarButton(icon: _?, :final prominent) => (
              GlassBarButtonKind.icon,
              prominent,
            ),
            GlassBarButton(:final prominent) => (
              GlassBarButtonKind.label,
              prominent,
            ),
          };
          if (prominent || !entry.sharesBackground) {
            close();
            leave(id);
            out.add([(id, _Button.item(entry, kind))]);
            continue;
          }
          if (run.isEmpty) leave(id);
          run.add((id, _Button.item(entry, kind)));
      }
    }
    close();
    return out;
  }

  void rememberButtons(GlassPageBarLink page) {
    for (final run in runs(page)) {
      for (final capsule in run) {
        for (final (id, button) in capsule) {
          buttons[id] = button;
        }
      }
    }
    if (_mayOverflow(page)) buttons[_moreIdOf(page)] = _moreButton(page);
  }

  /// Takes a declaration of [page] that draws as its last did
  /// ([GlassBarHost._drawnAlike]) with no build of the view: the page's
  /// buttons, and their callbacks in their inputs, which a build would set.
  /// Only while the page stands alone in the bar with no change waiting and
  /// nothing in its overflow menu, whose rows the view builds from the
  /// buttons; false leaves it to a build.
  bool handOver(GlassPageBarLink page) {
    if (changes.isNotEmpty ||
        _overflows[page] != null ||
        !identical(host._shown, page) ||
        host._measured(this).length != 1) {
      return false;
    }
    rememberButtons(page);
    for (final MapEntry(key: id, value: input) in _inputs.entries) {
      if (buttons[id] case final button?) {
        input.onPressed = _actionOf(button).onPressed;
      }
    }
    return true;
  }

  // Whether the page's bar may need an overflow button: a navigation bar's
  // lone trailing item never overflows on its own (iOS 27.2), the page's
  // leading items do; a toolbar builds its button once its layout folded
  // an item, which rebuilds the bar.
  bool _mayOverflow(GlassPageBarLink page) {
    if (!_navigation) return _overflows.containsKey(page);
    final sides = _sides(page);
    if (sides == null) return false;
    return sides.leading.isNotEmpty ||
        sides.title.isNotEmpty ||
        page._declaration?.titleMenu != null ||
        sides.trailing.fold(0, (n, capsule) => n + capsule.length) >= 2;
  }

  _Button _moreButton(GlassPageBarLink page) {
    final overflow = _overflows[page];
    return _Button.item(
      GlassBarButton(
        icon: const _MoreGlyph(),
        semanticLabel: moreLabel,
        menuChildren: [
          if (overflow != null && overflow.titleFolds)
            if (page._declaration?.titleMenu case final menu?)
              GlassMenuSection(children: menu),
          for (final id in overflow?.items ?? const <Object>[])
            if (_overflowEntryOf(id) case final entry?) entry,
        ],
      ),
      GlassBarButtonKind.icon,
    );
  }

  // The row of an item in the overflow menu, as UIKit's: its own
  // menuRepresentation; else its title (or semantic label) and icon, its
  // selection as the row's mark, disabled without an action; an item with a
  // menu a submenu of its action and its menu; a custom item none. The
  // row of its action highlights for its statesController.
  GlassMenuEntry? _overflowEntryOf(Object id) {
    final item = buttons[id]?.item;
    if (item == null) return null;
    if (item.menuRepresentation case final entry?) return entry;
    final title = _BandState._labelOf(item) ?? '';
    return switch (item) {
      GlassBarCustomItem() || GlassBarSearchItem() => null,
      GlassBarButton(
        :final icon,
        :final onPressed,
        :final selected,
        :final menuChildren?,
      ) =>
        GlassSubmenu(
          title: title,
          icon: icon,
          children: [
            if (onPressed != null)
              GlassMenuItem(
                title: title,
                icon: icon,
                state: selected
                    ? GlassMenuItemState.on
                    : GlassMenuItemState.off,
                onPressed: onPressed,
                onHighlightChanged: inputOf(id).highlight,
              ),
            ...menuChildren,
          ],
        ),
      GlassBarButton(:final icon, :final onPressed, :final selected) =>
        GlassMenuItem(
          title: title,
          icon: icon,
          enabled: onPressed != null,
          state: selected ? GlassMenuItemState.on : GlassMenuItemState.off,
          onPressed: onPressed,
          onHighlightChanged: inputOf(id).highlight,
        ),
    };
  }

  /// The buttons the view builds: every item a measured page has and every
  /// item the motion still draws.
  Map<Object, _Button> roster() {
    final pages = host._measured(this).toList();
    pages.forEach(standAsControlled);
    // Iterate in reverse so the top/shown page always wins shared identities
    // such as `_backId` during an interactive swipe or transition.
    for (final page in pages.reversed) {
      rememberButtons(page);
    }
    measuredIds = {
      for (final page in pages) ...[
        for (final run in runs(page))
          for (final capsule in run)
            for (final (id, _) in capsule) id,
        if (_mayOverflow(page)) _moreIdOf(page),
      ],
    };
    final ids = {...measuredIds, for (final frame in motion.items) frame.id};
    buttons.removeWhere((id, _) => !ids.contains(id));
    widths.removeWhere((id, _) => !ids.contains(id));
    _fillSizes.removeWhere((id, _) => !ids.contains(id));
    built = ids;
    return {for (final id in ids) id: buttons[id]!};
  }
}
