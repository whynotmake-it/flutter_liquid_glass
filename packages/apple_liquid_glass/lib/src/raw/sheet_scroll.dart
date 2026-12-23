part of 'sheet.dart';

/// What drags the sheet: a drag of its own, or one the scroll view inside it
/// hands on.
enum _SheetPull() {
  sheet,
  content,
}

/// What the sheet does with the drags of the scroll view inside it: a drag
/// down on content at its top moves the sheet, and a drag up expands it
/// first when it may; the content scrolls once the sheet has nowhere to go.
/// A form sheet's card does not follow a finger, through its content
/// either: the content scrolls and bounces as in any page, and content too
/// short to scroll leaves a swipe to the card, which it may dismiss.
final class _SheetHandoff(final _SheetViewState sheet)
    implements ScrollHandoff {
  @override
  bool get takesShortContent => sheet._stance is! FormSheetStance;

  @override
  bool takes(ScrollPosition position, double delta, {required bool begins}) =>
      sheet._stance is! FormSheetStance &&
      !sheet._heldBeside &&
      ((delta > 0 && position.pixels <= position.minScrollExtent) ||
          (delta < 0 && sheet._spec.scrollingExpandsSheet && sheet._canExpand));

  @override
  bool keeps(double delta) =>
      !sheet._heldBeside && (delta >= 0 || sheet._canExpand);

  @override
  bool dragBy(double delta) {
    sheet._scrollDragBy(delta);
    return sheet._pulledBy(_SheetPull.content);
  }

  @override
  void release(double velocity) =>
      sheet._release(_SheetPull.content, sheet._stamp, -velocity);
}
