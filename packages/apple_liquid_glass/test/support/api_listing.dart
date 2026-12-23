/// One declaration of the API listing (test/api/public_api.txt, written by
/// tool/api_listing): a line at the margin and the indented lines under it.
final class ListedDeclaration(
  /// The library it is listed under, such as
  /// `package:apple_liquid_glass/motion.dart`; empty before any.
  final String library,

  /// Its first line.
  final String header, {

  /// Whether it follows a `re-exported from` line of its library.
  required final bool reExported,
}) {
  /// The indented lines under [header]: its members, and the lines a long
  /// signature continues on.
  final List<String> lines = [];

  late final RegExpMatch? _declared = _declaration.firstMatch(header);

  /// What it declares: `class`, `mixin`, `enum`, `extension type`,
  /// `extension`, `typedef` or `function`; null for another line, such as a
  /// top-level variable or function written as its signature.
  String? get kind => _declared?.group(1);

  /// The name it declares, or null where [kind] is.
  String? get name => _declared?.group(2);

  /// The class a `class` extends, or null.
  String? get superclass => _declared?.group(3);

  /// The name it declares: [name], or the name of a top-level function or
  /// variable, written as its signature or named by reference
  /// (`variable name (see package:...)`); null for another line.
  String? get declares =>
      name ??
      _reference.firstMatch(header)?.group(1) ??
      _topLevel.firstMatch(header)?.group(1);

  /// Whether it is listed in full under another library and only named
  /// here, `(see package:...)`.
  bool get byReference => header.contains('(see package:');

  /// Whether it declares a class, mixin, enum or extension, which list
  /// members.
  bool get hasMembers => switch (kind) {
    'class' || 'mixin' || 'enum' || 'extension type' || 'extension' => true,
    _ => false,
  };

  /// [lines] by member: a member's first line, then the lines its signature
  /// continues on (indented further, or closing a bracket).
  List<List<String>> get members {
    final members = <List<String>>[];
    for (final line in lines) {
      final continues =
          line.startsWith('   ') ||
          line.trimLeft().startsWith('}') ||
          line.trimLeft().startsWith(')');
      if (continues && members.isNotEmpty) {
        members.last.add(line);
      } else if (!continues) {
        members.add([line]);
      }
    }
    return members;
  }
}

final _declaration = RegExp(
  r'^(?:(?:abstract|final|sealed|base|interface|mixin)\s+)*'
  r'(class|mixin|enum|extension type|extension|typedef|function)\s+(\w+)'
  r'(?:<[^>]*>)?(?:\s+extends\s+(\w+))?',
);

final _reference = RegExp(r'^\w+ (\w+) \(see package:');

final _topLevel = RegExp(r'\b([a-z]\w*)(?:<[^()]*>)?(?:\(|$)');

/// The declarations of [listing], the text of an API listing, in order.
List<ListedDeclaration> readApiListing(String listing) {
  final declarations = <ListedDeclaration>[];
  var library = '';
  var reExported = false;
  for (final line in listing.split('\n')) {
    if (line.trim().isEmpty) continue;
    if (line.startsWith('# package:')) {
      library = line.substring('# '.length);
      reExported = false;
      continue;
    }
    if (line.startsWith(' ')) {
      if (declarations.isNotEmpty) declarations.last.lines.add(line);
      continue;
    }
    if (line.startsWith('re-exported from')) reExported = true;
    declarations.add(
      ListedDeclaration(library, line, reExported: reExported),
    );
  }
  return declarations;
}

/// The names the motion libraries export: every declaration shown under
/// `package:apple_liquid_glass/motion.dart` or a library of `motion/`, in
/// full or by reference.
///
/// The rules about the glass library's own API leave them out: the motion
/// libraries' API is springs and input, by design.
Set<String> motionNames(List<ListedDeclaration> declarations) => {
  for (final declaration in declarations)
    if (declaration.library == 'package:apple_liquid_glass/motion.dart' ||
        declaration.library.startsWith('package:apple_liquid_glass/motion/'))
      ?declaration.name,
};
