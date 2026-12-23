import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A bar item read as [name] whose icon is a 22 point box, the glyph size
/// the bars' capsule and padding laws are measured against, keyed
/// `Key(name)` unless [keyGlyph] is false.
///
/// The item takes [key] alone: a keyed item crosses pages on a push, an
/// unkeyed one belongs to its page.
GlassBarItem barIcon(
  String name, {
  LocalKey? key,
  bool keyGlyph = true,
  VoidCallback? onPressed,
}) => GlassBarItem(
  key: key,
  icon: SizedBox.square(key: keyGlyph ? Key(name) : null, dimension: 22),
  semanticLabel: name,
  onPressed: onPressed ?? () {},
);
