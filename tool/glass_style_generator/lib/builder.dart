/// The build_runner builder of apple_liquid_glass's styles.
///
/// A style asks for its members by mixing in `_$` and its own name, and its
/// library holds them in a `.style.g.dart` part:
///
/// ```dart
/// part 'package:apple_liquid_glass/src/widgets/controls/switch.style.g.dart';
///
/// class GlassSwitchStyle extends GlassStyle<GlassSwitchStyle>
///     with _$GlassSwitchStyle {
///   const GlassSwitchStyle({this.thumbColor, this.builder});
///
///   final WidgetStateProperty<Color?>? thumbColor;
///   final GlassSwitchBuilder? builder;
/// }
/// ```
///
/// Each field merges and lerps by its type: a state property state by
/// state, a color as a dynamic color, a text style attribute by attribute,
/// a nested style by its own members, a type with a static `lerp` by it, and
/// anything else jumps at the middle. A field null at one end of a lerp
/// jumps at the middle, since a null falls through to what lies under it.
library;

import 'package:analyzer/dart/ast/ast.dart';
import 'package:build/build.dart';
import 'package:dart_style/dart_style.dart';
import 'package:glass_style_generator/src/style_generator.dart';

/// Writes `<library>.style.g.dart` for each library with a style.
Builder glassStyleBuilder(BuilderOptions options) => const _StyleBuilder();

class _StyleBuilder implements Builder {
  const _StyleBuilder();

  @override
  Map<String, List<String>> get buildExtensions => const {
    '.dart': ['.style.g.dart'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final input = buildStep.inputId;
    final resolver = buildStep.resolver;
    if (!await resolver.isLibrary(input)) return;
    final library = await resolver.libraryFor(input);
    final code = await generateStyles(library, resolver);
    if (code == null) return;
    final output = buildStep.allowedOutputs.single;
    final name = output.pathSegments.last;
    final package =
        'package:${output.package}/'
        '${output.path.substring('lib/'.length)}';
    final unit = await resolver.compilationUnitFor(input);
    final parts = unit.directives.whereType<PartDirective>();
    if (!parts.any((p) => {name, package}.contains(p.uri.stringValue))) {
      throw StateError("${input.uri} holds styles: add part '$package';");
    }
    final source =
        '// GENERATED CODE - DO NOT MODIFY BY HAND\n\n'
        "part of '${input.pathSegments.last}';\n\n"
        '$code';
    final formatter = DartFormatter(
      languageVersion: library.languageVersion.effective,
    );
    await buildStep.writeAsString(output, formatter.format(source));
  }
}
