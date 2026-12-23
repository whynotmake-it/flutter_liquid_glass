part of 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';

/// Where a point lands on an open menu: on its rows, its flexed frame or
/// the area a held finger keeps it open in.
extension _MenuHits on MenuMotion {
  /// The area a finger that opened the menu by holding leaves to choose:
  /// the button, or a context menu's lifted preview.
  Rect get _holdArea {
    final attachment = _attachment;
    if (attachment == null) return _source.shape;
    return attachment.preview.shift(_shift);
  }

  /// [position] mapped back through the flex: where the unflexed menu has
  /// what the flexed one shows at [position].
  Offset _unflexed(Offset position) =>
      unflexPoint(position, _stretch, _cardStretch);

  /// Whether [position] is on the menu as it shows, flexed.
  bool _onMenu(Offset position) => menuRect.contains(_unflexed(position));

  /// [position] in the unflexed menu mapped through the flex: where the
  /// flexed menu shows it; the inverse of [_unflexed].
  Offset _flexed(Offset position) =>
      flexPoint(position, _stretch, _cardStretch);

  MenuFlex get _topFlex {
    final top = topCard;
    return top == 0 ? _flex : _stack.all[top - 1].flex;
  }

  bool _onWidgetRow(Offset shown) {
    final position = _unflexed(shown);
    final frame = menuRect;
    if (!frame.contains(position)) return false;
    final local = position - frame.topLeft;
    final top = topCard;
    final card = cards[top];
    final at = top == 0
        ? local + Offset(0, scrollOffset)
        : local - card.rect.topLeft;
    return card.layout.elements.any(
      (MenuPlaced element) =>
          element.kind == MenuPlacedKind.widget && element.rect.contains(at),
    );
  }
}
