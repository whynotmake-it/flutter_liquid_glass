import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/src/stage/paper.dart';

/// The photos a demo may show, as pages, cards or a backdrop.
enum Photo() {
  aurora,
  alpine,
  bloom,
  coast,
  city,
  dunes;

  ImageProvider get image => AssetImage(
    'assets/backdrops/$name.webp',
    package: 'apple_liquid_glass_example',
  );
}

/// What lies under a demo.
@immutable
sealed class const Backdrop() {
  /// One color, or [dark] in the dark appearance.
  const factory Backdrop.color(Color color, {Color? dark}) = ColorBackdrop;

  static const Backdrop aurora = PhotoBackdrop(Photo.aurora);
  static const Backdrop alpine = PhotoBackdrop(Photo.alpine);
  static const Backdrop bloom = PhotoBackdrop(Photo.bloom);
  static const Backdrop coast = PhotoBackdrop(Photo.coast);
  static const Backdrop city = PhotoBackdrop(Photo.city);
  static const Backdrop dunes = PhotoBackdrop(Photo.dunes);

  /// The color of the site's page.
  static const Backdrop page = PageBackdrop();

  /// A test target of ruled lines, numerals and a Siemens star, which shows
  /// how glass bends better than any photo.
  static const Backdrop grid = PaperBackdrop(RuledPaper.new);

  /// Rows of large ruled text.
  static const Backdrop type = PaperBackdrop(LetteredPaper.new);

  Widget build(BuildContext context);
}

final class const PhotoBackdrop(final Photo photo) extends Backdrop {
  @override
  Widget build(BuildContext context) =>
      Image(image: photo.image, fit: BoxFit.cover);
}

final class const PageBackdrop() extends Backdrop {
  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: PageColor.of(context));
}

final class const ColorBackdrop(final Color color, {final Color? dark})
    extends Backdrop {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: switch (GlassTraits.of(context).brightness) {
      Brightness.dark => dark ?? color,
      Brightness.light => color,
    },
  );
}

final class const PaperBackdrop(
  final CustomPainter Function(PaperInk ink) paper,
) extends Backdrop {
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: paper(PaperInk.of(GlassTraits.of(context).brightness)),
      size: Size.infinite,
    ),
  );
}

/// The color of the page the site stages its demos on.
class const PageColor({
  required final Color? color,
  required super.child,
  super.key,
}) extends InheritedWidget {
  static const light = Color(0xFFF1F5F3);
  static const dark = Color(0xFF182C27);

  static Color of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageColor>()?.color ??
      switch (GlassTraits.of(context).brightness) {
        Brightness.dark => dark,
        Brightness.light => light,
      };

  @override
  bool updateShouldNotify(PageColor oldWidget) => color != oldWidget.color;
}
